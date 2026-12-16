# Changelog

## [0.1.0]

- `rex-run` command: runs a command in a Rex pane below Claude's, waits, prints the exit code and
  the last lines, and exits with the command's code; `wait` and `close` subcommands, detached runs
  for servers.
- `SessionStart` note telling Claude it is inside Rex and when to use `rex-run`.
- `rex-run` skill with the options and rules.
- Does nothing outside Rex (`$REX_BLOCK` unset).
