#!/usr/bin/env python3
"""Print how many sessions used each skill in the last 30 and 90 days.

Reads logs Codex and Claude Code already write. Saves nothing and never prints
message text. Sessions run inside this repo don't count.
"""
import json
import re
import sys
from collections import Counter
from dataclasses import dataclass, field
from datetime import datetime, timedelta, timezone
from pathlib import Path

try:
    from compression import zstd  # Python 3.14+
except ImportError:
    zstd = None

WINDOWS = (30, 90)
SKILL_FILE = re.compile(r'skills/([\w.-]+)/SKILL\.md')
COMMAND = re.compile(r'<command-name>/?([\w:.-]+)</command-name>')


@dataclass
class AgentUsage:
    last_used: dict = field(default_factory=dict)  # (skill, session id) -> datetime
    earliest: datetime = None
    skipped_files: int = 0

    def saw(self, when):
        if self.earliest is None or when < self.earliest:
            self.earliest = when

    def used(self, skill, session, when):
        key = (skill, session)
        self.last_used[key] = max(when, self.last_used.get(key, when))


def parse_time(value):
    try:
        when = datetime.fromisoformat(value.replace('Z', '+00:00'))
    except (AttributeError, ValueError):
        return None
    return when if when.tzinfo else when.replace(tzinfo=timezone.utc)


def in_repo(cwd, repo):
    """True for this repo, anything inside it, and worktrees with its folder name."""
    return isinstance(cwd, str) and repo.name in Path(cwd).parts


def records(path, markers):
    """Yield the JSON objects on lines holding a marker, plus the first line."""
    opener = zstd.open if path.suffix == '.zst' else open
    with opener(path, 'rt', encoding='utf-8', errors='replace') as lines:
        for n, line in enumerate(lines):
            if n and not any(m in line for m in markers):
                continue
            try:
                record = json.loads(line)
            except ValueError:  # cut off mid-line, for example by a running session
                continue
            if isinstance(record, dict):
                yield record


def as_dict(value):
    return value if isinstance(value, dict) else {}


def collect_codex(home, repo):
    found = AgentUsage()
    base = home / '.codex'
    paths = [p for d in ('sessions', 'archived_sessions') for p in (base / d).rglob('*.jsonl*')
             if p.name.endswith(('.jsonl', '.jsonl.zst'))]
    for path in paths:
        if path.suffix == '.zst' and zstd is None:
            found.skipped_files += 1
            continue
        session, cwd, uses = path.name, None, []
        try:
            for record in records(path, ('SKILL.md',)):
                payload, when = as_dict(record.get('payload')), parse_time(record.get('timestamp'))
                if when is None:
                    continue
                found.saw(when)
                if record.get('type') == 'session_meta':
                    if cwd is None:  # a subagent's log can repeat its parent's header
                        session = payload.get('parent_thread_id') or payload.get('id') or session
                        cwd = payload.get('cwd')
                elif record.get('type') == 'response_item':
                    key = {'function_call': 'arguments', 'custom_tool_call': 'input'}.get(payload.get('type'))
                    text = payload.get(key) if key else None
                    if isinstance(text, str):
                        uses += [(name, when) for name in SKILL_FILE.findall(text)]
        except Exception:  # unreadable or damaged file; keep what was read before the damage
            found.skipped_files += 1
        if not in_repo(cwd, repo):
            for name, when in uses:
                found.used(name, session, when)
    return found


def claude_skills(record, repo_skills):
    name = record.get('attributionSkill')
    if isinstance(name, str):
        yield name
    content = as_dict(record.get('message')).get('content')
    if isinstance(content, str):
        yield from (n for n in COMMAND.findall(content) if n in repo_skills)
    elif isinstance(content, list):
        for block in map(as_dict, content):
            name = as_dict(block.get('input')).get('skill')
            if block.get('type') == 'tool_use' and block.get('name') == 'Skill' and isinstance(name, str):
                yield name


def collect_claude(home, repo, repo_skills):
    found = AgentUsage()
    for path in (home / '.claude' / 'projects').rglob('*.jsonl'):
        try:
            for record in records(path, ('"Skill"', 'attributionSkill', '<command-name>')):
                when = parse_time(record.get('timestamp'))
                if when is None:
                    continue
                found.saw(when)
                if in_repo(record.get('cwd'), repo):
                    continue
                for name in claude_skills(record, repo_skills):
                    found.used(name, record.get('sessionId') or path.name, when)
        except OSError:
            found.skipped_files += 1
    return found


def counts(found, now, days):
    since = now - timedelta(days=days)
    return dict(Counter(skill for (skill, _), when in found.last_used.items() if when >= since))


def report(usages, repo_skills, now):
    columns = [(f'{agent} {days}d', counts(found, now, days)) for agent, found in usages.items() for days in WINDOWS]
    names = set(repo_skills).union(*(c for _, c in columns))
    names = sorted(names, key=lambda n: (n not in repo_skills, n))
    width = max([len(n) for n in names] + [5]) + 2
    lines = ['Sessions that used each skill. This repo\'s skills come first.', '',
             'skill'.ljust(width) + '  '.join(title for title, _ in columns)]
    lines += [n.ljust(width) + '  '.join(str(c.get(n, 0)).rjust(len(title)) for title, c in columns) for n in names]
    lines.append('')
    for agent, found in usages.items():
        note = f'{agent} logs go back to {found.earliest:%Y-%m-%d}' if found.earliest else f'{agent}: no logs found'
        if found.skipped_files:
            note += f'; {found.skipped_files} file{"s" * (found.skipped_files != 1)} skipped, so counts may be low'
            if zstd is None:
                note += ' (older logs need Python 3.14)'
        lines.append(note)
    lines.append('Cursor, Trae and DSH: not measured')
    return '\n'.join(lines)


def main():
    repo, home = Path(__file__).resolve().parent.parent, Path.home()
    skills = sorted(p.parent.name for p in (repo / 'docs/ai/skills').glob('*/SKILL.md'))
    print(report({'Codex': collect_codex(home, repo), 'Claude Code': collect_claude(home, repo, skills)},
                 skills, datetime.now(timezone.utc)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
