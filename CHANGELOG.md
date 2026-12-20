# Changelog

## [Unreleased]

- `-r`/`--ready REGEX`: `rex-run` returns as soon as a dev server prints its startup line, with the
  server still running in its pane.

## [0.2.0]

- Releases are automatic: when a version bump reaches `main` and the tests pass, CI creates the
  tag and GitHub release from the CHANGELOG entry.
- `PreToolUse` hook: when Claude runs a build, test suite or docker build in plain Bash inside Rex,
  it adds a reminder to use `rex-run` next time. Never blocks; `CC_REX_NUDGE=0` turns it off.

## [0.1.0]

- `rex-run` command: runs a command in a Rex pane below Claude's, waits, prints the exit code and
  the last lines, and exits with the command's code; `wait` and `close` subcommands, detached runs
  for servers.
- `SessionStart` note telling Claude it is inside Rex and when to use `rex-run`.
- `rex-run` skill with the options and rules.
- Does nothing outside Rex (`$REX_BLOCK` unset).
