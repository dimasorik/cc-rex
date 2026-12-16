#!/bin/sh
# Adds a short note to Claude's context, only when Claude Code runs inside a Rex pane.
[ -n "${REX_BLOCK:-}" ] || exit 0
cat <<NOTE
cc-rex: you are running inside a Rex terminal pane (REX_BLOCK=$REX_BLOCK). For long or noisy commands the user may want to watch (Maven/Gradle builds, test suites, docker build/compose, deploy scripts), run \`rex-run '<command>'\` through Bash instead of the plain command: it runs in a new pane below yours, waits, prints the exit code and the last lines, and exits with the command's code. Keep quick commands (git, rg, ls, short scripts) in plain Bash. Load the rex-run skill for its options.
NOTE
