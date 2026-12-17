# Security

- The game is offline single-player. It makes no network calls.
- No passwords, API keys, signing keys or private credentials may be committed.
- Debug builds only. Release signing keys must stay outside the repository and be passed through CI secrets.
- Save files are local JSON with a version number and a backup. Bad data falls back to the backup and never runs code.
- Report security issues to the repository owner through GitHub issues. Do not include secrets in the report.
