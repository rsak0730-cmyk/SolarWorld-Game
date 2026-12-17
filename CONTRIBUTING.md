# Contributing

1. Make a branch with a clear name, for example `feat/animals`.
2. Keep gameplay rules in `src/core/` as pure classes, so they can be tested.
3. Add checks to `tests/run_tests.gd` for each rule you change or add.
4. Run before pushing:

```
godot --headless --path . --import
godot --headless --path . -s res://tests/run_tests.gd
```

5. Do not commit secrets, signing keys, API keys or unlicensed assets.
6. Use clear commit messages. Do not force-push shared branches.
