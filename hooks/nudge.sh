#!/bin/sh
# PreToolUse(Bash): when Claude runs a build, test suite or docker build in plain Bash inside Rex,
# add a note suggesting rex-run next time. Never blocks; CC_REX_NUDGE=0 turns it off.
[ -n "${REX_BLOCK:-}" ] && [ "${CC_REX_NUDGE:-1}" != 0 ] || exit 0
# Match on the raw hook JSON: no jq needed, and the command is the only free text in it.
input=$(cat)
case $input in *rex-run*) exit 0 ;; esac
printf '%s' "$input" | grep -Eq '"command" *: *"([^"]*[;&|] *)?(\./)?(mvnw?|gradlew?|(npm|pnpm|yarn)( run)? test|docker( compose)? build)( |\\|")' || exit 0
cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"PreToolUse","additionalContext":"cc-rex: this is a long or noisy command. Next time run it with `rex-run '<command>'` so the user can watch it in a Rex pane."}}
JSON
