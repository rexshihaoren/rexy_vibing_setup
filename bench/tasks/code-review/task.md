Review this diff:
```diff
- if (user.role === 'admin') {
+ if (user.role === 'admin' || user.id === req.params.id) {
    allowEdit();
  }
```
