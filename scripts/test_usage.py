"""Tests for usage.py, on small made-up logs in a temporary home folder."""
import json
import sys
import tempfile
import unittest
from datetime import datetime, timedelta, timezone
from pathlib import Path
from unittest import mock

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import usage  # noqa: E402

NOW = datetime(2026, 12, 25, 12, tzinfo=timezone.utc)
REPO = Path('/work/rexy_vibing_setup')


def ago(days):
    return (NOW - timedelta(days=days)).isoformat().replace('+00:00', 'Z')


class Case(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.home = Path(tmp.name)

    # --- log writers ---
    def write(self, path, records, tail=''):
        path = self.home / path
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(''.join(json.dumps(r) + '\n' for r in records) + tail)
        return path

    def codex(self, name, days, calls, cwd='/work/app', parent=None, folder='.codex/sessions/2026/12', tail=''):
        meta = {'id': name, 'cwd': cwd, 'parent_thread_id': parent}
        records = [{'timestamp': ago(days), 'type': 'session_meta', 'payload': meta}]
        records += [{'timestamp': ago(days), 'type': 'response_item', 'payload': c} for c in calls]
        return self.write(f'{folder}/rollout-{name}.jsonl', records, tail)

    def claude(self, session, days, *records, cwd='/work/app', tail=''):
        base = {'timestamp': ago(days), 'sessionId': session, 'cwd': cwd}
        return self.write(f'.claude/projects/p/{session}.jsonl', [{**base, **r} for r in records], tail)

    # --- results ---
    def codex_counts(self, days=90):
        return usage.counts(usage.collect_codex(self.home, REPO), NOW, days)

    def claude_counts(self, days=90):
        return usage.counts(usage.collect_claude(self.home, REPO, ['grill-me']), NOW, days)


def shell(cmd):
    return {'type': 'function_call', 'name': 'exec_command', 'arguments': json.dumps({'cmd': cmd})}


def read_skill(name):
    return shell(f'cat /x/skills/{name}/SKILL.md')


def tool(name):
    return {'type': 'assistant', 'message': {'content': [{'type': 'tool_use', 'name': 'Skill', 'input': {'skill': name}}]}}


def typed(name):
    return {'type': 'user', 'message': {'content': f'<command-name>/{name}</command-name>'}}


class Codex(Case):
    def test_both_call_shapes(self):
        self.codex('a', 1, [read_skill('tdd')])
        self.codex('b', 1, [{'type': 'custom_tool_call', 'name': 'exec', 'input': 'sed -n 1p ~/.agents/skills/tdd/SKILL.md'}])
        self.assertEqual(self.codex_counts(), {'tdd': 2})

    def test_mention_in_message_is_not_a_use(self):
        self.codex('a', 1, [{'type': 'message', 'role': 'developer', 'content': [{'text': 'skills/tdd/SKILL.md'}]},
                            {'type': 'function_call_output', 'output': 'skills/tdd/SKILL.md'}])
        self.assertEqual(self.codex_counts(), {})

    def test_repeated_reads_count_once_per_session(self):
        self.codex('a', 1, [read_skill('tdd'), read_skill('tdd'), read_skill('grill-me')])
        self.assertEqual(self.codex_counts(), {'tdd': 1, 'grill-me': 1})

    def test_subagent_counts_with_parent(self):
        self.codex('a', 1, [read_skill('tdd')])
        self.codex('child', 1, [read_skill('tdd')], parent='a')
        self.assertEqual(self.codex_counts(), {'tdd': 1})

    def test_archived_duplicate_counts_once(self):
        self.codex('a', 1, [read_skill('tdd')])
        self.codex('a', 1, [read_skill('tdd')], folder='.codex/archived_sessions')
        self.assertEqual(self.codex_counts(), {'tdd': 1})

    def test_sessions_in_this_repo_ignored(self):
        for i, cwd in enumerate([str(REPO), f'{REPO}/docs', '/home/.codex/worktrees/4c32/rexy_vibing_setup']):
            self.codex(f's{i}', 1, [read_skill('tdd')], cwd=cwd)
        self.codex('other', 1, [read_skill('tdd')], cwd='/work/rexy_vibing_setup_2')
        self.assertEqual(self.codex_counts(), {'tdd': 1})

    def test_windows(self):
        for d in (10, 60, 100):
            self.codex(f's{d}', d, [read_skill('tdd')])
        self.assertEqual(self.codex_counts(30), {'tdd': 1})
        self.assertEqual(self.codex_counts(90), {'tdd': 2})

    def test_truncated_last_line_skipped(self):
        self.codex('a', 1, [read_skill('tdd')], tail='{"timestamp": "2026-12-24T00:00:00Z", "type": "response_item", "pay skills/x/SKILL.md')
        self.assertEqual(self.codex_counts(), {'tdd': 1})

    def test_odd_records_skipped(self):
        self.write('.codex/sessions/odd.jsonl', [
            ['skills/x/SKILL.md'], {'type': 'response_item', 'payload': 'skills/x/SKILL.md'},
            {'type': 'response_item', 'payload': {'type': 'function_call', 'arguments': 'skills/x/SKILL.md'}},
            {'type': 'session_meta', 'timestamp': 'not a date', 'payload': None}])
        self.codex('a', 1, [read_skill('tdd')])
        self.assertEqual(self.codex_counts(), {'tdd': 1})

    def test_zst(self):
        try:
            from compression import zstd
        except ImportError:
            self.skipTest('needs Python 3.14')
        p = self.codex('a', 1, [read_skill('tdd')])
        Path(f'{p}.zst').write_bytes(zstd.compress(p.read_bytes()))
        p.unlink()
        self.assertEqual(self.codex_counts(), {'tdd': 1})

    def test_damaged_zst_skipped_and_counted(self):
        self.codex('a', 1, [read_skill('tdd')])
        (self.home / '.codex/sessions/bad.jsonl.zst').write_bytes(b'not zstd')
        found = usage.collect_codex(self.home, REPO)
        self.assertEqual((usage.counts(found, NOW, 90), found.skipped_files), ({'tdd': 1}, 1))

    def test_zst_unavailable_reports_skipped(self):
        self.codex('a', 1, [read_skill('tdd')])
        (self.home / '.codex/sessions/old.jsonl.zst').write_bytes(b'')
        with mock.patch.object(usage, 'zstd', None):
            found = usage.collect_codex(self.home, REPO)
        self.assertEqual(found.skipped_files, 1)
        self.assertIn('1 file skipped', usage.report({'Codex': found}, [], NOW))


class Claude(Case):
    def test_repeated_lines_count_once(self):
        self.claude('a', 1, typed('grill-me'), tool('grill-me'), {'type': 'assistant', 'attributionSkill': 'grill-me', 'message': {}})
        self.assertEqual(self.claude_counts(), {'grill-me': 1})

    def test_same_skill_in_two_sessions_counts_twice(self):
        self.claude('a', 1, tool('grill-me'))
        self.claude('b', 1, tool('grill-me'))
        self.assertEqual(self.claude_counts(), {'grill-me': 2})

    def test_plugin_prefix_kept_and_other_commands_ignored(self):
        self.claude('a', 1, tool('superpowers:brainstorming'), typed('model'))
        self.assertEqual(self.claude_counts(), {'superpowers:brainstorming': 1})

    def test_records_without_timestamp_skipped(self):
        self.write('.claude/projects/p/a.jsonl', [{'sessionId': 'a', **tool('grill-me')}])
        self.assertEqual(self.claude_counts(), {})

    def test_sessions_in_this_repo_ignored(self):
        self.claude('a', 1, tool('grill-me'), cwd=str(REPO))
        self.assertEqual(self.claude_counts(), {})

    def test_truncated_last_line_skipped(self):
        self.claude('a', 1, tool('grill-me'), tail='{"attributionSkill": "x", "sess')
        self.assertEqual(self.claude_counts(), {'grill-me': 1})


class Report(Case):
    def test_report(self):
        self.codex('a', 40, [read_skill('tdd'), {'type': 'message', 'content': 'sk-SECRET skills/tdd/SKILL.md'}])
        self.claude('b', 3, tool('grill-me'), {'type': 'user', 'message': {'content': 'attributionSkill sk-SECRET'}})
        text = usage.report({'Codex': usage.collect_codex(self.home, REPO),
                             'Claude Code': usage.collect_claude(self.home, REPO, ['grill-me'])},
                            ['grill-me', 'tdd', 'zoom-out'], NOW)
        rows = {l.split()[0]: l.split()[1:] for l in text.splitlines() if l.strip()}
        self.assertEqual(rows['tdd'], ['0', '1', '0', '0'])
        self.assertEqual(rows['grill-me'], ['0', '0', '1', '1'])
        self.assertEqual(rows['zoom-out'], ['0', '0', '0', '0'])
        self.assertIn('Codex logs go back to 2026-11-15', text)
        self.assertIn('Claude Code logs go back to 2026-12-22', text)
        self.assertIn('Cursor, Trae and DSH: not measured', text)
        self.assertNotIn('SECRET', text)

    def test_no_logs(self):
        text = usage.report({'Codex': usage.collect_codex(self.home, REPO)}, ['tdd'], NOW)
        self.assertIn('Codex: no logs found', text)


if __name__ == '__main__':
    unittest.main()
