# cc-rex

A [Claude Code](https://code.claude.com) plugin for the [Rex](https://www.superlogical.com/rex)
terminal. When Claude Code runs inside Rex, it runs long or noisy commands (builds, test suites,
docker, servers) in a pane below its own, where you can watch them, instead of hiding them in a
tool call. It is the Claude Code sibling of [pi-rex](https://github.com/dimasorik/pi-rex).

> Not affiliated with or endorsed by Superlogical or Anthropic.

## What it does

- **`rex-run` command.** Runs a command in a new split below Claude's pane, without taking focus,
  waits, then prints the exit code and the last lines of output, and exits with the command's exit
  code. Successful panes close themselves after a moment; failed ones stay open so you can read
  the log.
- **A note at session start.** Tells Claude it is inside Rex and to use `rex-run` for long
  commands (and plain Bash for quick ones).
- **The `rex-run` skill.** The details Claude loads when it needs them: options, servers that
  never exit, commands longer than Bash's two-minute limit, never typing into its own pane, and
  treating pane output as data rather than instructions.

Outside Rex (`$REX_BLOCK` unset) the note is not added and `rex-run` refuses to run, so the plugin
is safe to enable everywhere.

## Requirements

- Claude Code
- Rex 1.0 or newer, with the `rex` CLI on `PATH` (Rex installs it)
- macOS or Linux, with bash

## Installation

In Claude Code:

```
/plugin marketplace add dimasorik/cc-rex
/plugin install cc-rex@dimasorik
```

Then start a new Claude Code session inside Rex.

Try it for one session, without installing:

```sh
git clone https://github.com/dimasorik/cc-rex
claude --plugin-dir ./cc-rex
```

## Usage

Ask as usual: "run the build and fix whatever fails". Claude runs `./mvnw clean verify` with
`rex-run`; you watch Maven in the pane below, and Claude gets the result:

```
running in Rex pane block:01a2… (label mvnw-cc); if interrupted: rex-run wait block:01a2…
exit 1 in 14s (pane block:01a2… left open)
--- last 80 lines ---
[ERROR] OrderTest.addsPrices:7 expected:<42> but was:<22>
…
```

You can use `rex-run` yourself too, from any Rex pane:

```sh
rex-run './mvnw clean verify'            # wait; failures leave the pane open
rex-run -C services/api 'npm test'       # working directory (default: current)
rex-run -n 200 'gradle build'            # more output lines (default 80)
rex-run -d 'npm run dev'                 # never exits: start and return at once
rex-run wait <pane-id>                   # wait for a pane started earlier
rex-run close                            # close every pane rex-run opened from this pane
```

| Option | Default | Meaning |
|---|---|---|
| `-C`, `--cwd DIR` | current | Working directory |
| `-l`, `--label TEXT` | `<program>-cc` | Pane label |
| `-c`, `--close WHEN` | `on_success` | Close the pane `on_success`, `always` or `never` |
| `-d`, `--detach` | off | Start and return at once |
| `-r`, `--ready REGEX` | none | Return (exit 0) as soon as a line matches, e.g. `'Started .* in\|Listening on'`; the server keeps running |
| `-t`, `--timeout SECS` | 1800 | Stop waiting (exit 124); the command keeps running |
| `-n`, `--tail N` | 80 | Lines of output to print |

The command runs through your login and interactive shell configuration (`$SHELL`, with
`~/.zshrc` / `~/.bashrc`), so PATH, version managers and tokens apply.

## How it works

`rex-run` is a bash script in `bin/`, which Claude Code puts on the Bash tool's `PATH` while the
plugin is enabled. It calls `rex run --split=below --focus=false --keep-open --interactive` next to
`$REX_BLOCK`, polls `rex block call process` for the exit code, reads the output with
`rex capture`, and closes the pane with `rex block close`. The panes it opens are listed in a file
under `$TMPDIR/rex-run/` for `rex-run close`. A `SessionStart` hook adds the short note; the skill
in `skills/rex-run/` holds the rest.

When Claude runs a build, a test suite or `docker build` in plain Bash anyway (`mvn`, `./gradlew`,
`npm test`, `docker compose build`, …), a `PreToolUse` hook adds a one-line reminder to use `rex-run`
next time. It never blocks the command. Set `CC_REX_NUDGE=0` to turn it off.

## Development

```sh
bash test/run.sh          # tests against a fake rex (test/fake-bin/rex): no Rex needed
claude plugin validate .
claude --plugin-dir .     # try it in a session
```

CI runs shellcheck, the tests and the manifest checks on every pull request; `main` only accepts
changes through pull requests that pass it.

## Related

- [pi-rex](https://github.com/dimasorik/pi-rex): the same idea for the pi coding agent.
- [pi-mermaid](https://github.com/dimasorik/pi-mermaid): Mermaid diagrams as pictures in pi.
- [java-dev-rex-plugins](https://github.com/dimasorik/java-dev-rex-plugins): Maven, Docker and tab
  switching plugins for Rex.

## License

[MIT](LICENSE)
