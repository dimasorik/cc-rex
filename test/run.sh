#!/usr/bin/env bash
# Tests rex-run against a fake rex (test/fake-bin/rex): bash test/run.sh
# Checks are passed to eval in single quotes, so they expand when they run.
# shellcheck disable=SC2016,SC2034
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
export PATH="$root/test/fake-bin:$PATH" REX_RUN_POLL=0.1 REX_RUN_CLOSE_DELAY=0 SHELL=/bin/sh
passed=0 failed=0

setup() {
  FAKE_REX=$(mktemp -d) TMPDIR=$(mktemp -d)
  export FAKE_REX TMPDIR REX_BLOCK=block:agent
}
check() { # check NAME CONDITION...
  local name=$1; shift
  if "$@"; then passed=$((passed + 1)); echo "ok    $name"
  else failed=$((failed + 1)); echo "FAIL  $name"; echo "      out: ${out//$'\n'/ | }"; fi
}
has() { [[ "$out" == *"$1"* ]]; }
run() { out=$("$root/bin/rex-run" "$@" 2>&1); rc=$?; }
closed() { sleep 0.3; grep -qx "$1" "$FAKE_REX/closed" 2>/dev/null; }

setup; run -n 2 'echo one; echo two; echo three; exit 3'
check "failure: exit code passed through" [ "$rc" = 3 ]
check "failure: reports exit and keeps the pane" has "exit 3 in"
check "failure: pane left open" has "pane block:fake-1 left open"
check "failure: only the last lines" eval 'has "two
three" && ! has one'
check "failure: pane not closed" eval '! closed block:fake-1'

setup; mkdir -p "$TMPDIR/proj"; run -C "$TMPDIR/proj" './mvnw clean verify || true'
args=$(cat "$FAKE_REX/run.1.args")
check "success: exit 0" [ "$rc" = 0 ]
check "success: pane closed" closed block:fake-1
check "success: split below the agent's pane" eval '[[ "$args" == *"--split=below"*"-b"$'"'\n'"'"block:agent"* ]]'
check "success: label from the program" eval '[[ "$args" == *$'"'\n'"'mvnw-cc$'"'\n'"'* ]]'
check "success: working directory" eval '[[ "$args" == *"$TMPDIR/proj"* ]]'
check "success: command through the shell" eval '[[ "$args" == *"/bin/sh"$'"'\n'"'"-c"$'"'\n'"'"./mvnw clean verify || true" ]]'

setup; run -c never true
check "close never: pane stays" eval '[ "$rc" = 0 ] && ! closed block:fake-1'
setup; run -c always false
check "close always: failed pane closed" eval '[ "$rc" = 1 ] && closed block:fake-1'

setup; run -d 'sleep 1; exit 5'
check "detach: returns at once with the pane ID" eval '[ "$rc" = 0 ] && has "rex-run wait block:fake-1"'
run wait block:fake-1 -t 0
check "timeout: exits 124, command still running" eval '[ "$rc" = 124 ] && has "still running"'
run wait block:fake-1
check "wait: picks the pane up again" eval '[ "$rc" = 5 ] && has "exit 5"'

setup; run -d 'sleep 5'; run -d 'sleep 5'
run close
check "close: closes every pane it opened" eval 'has "closed 2" && closed block:fake-1 && closed block:fake-2'
echo block:agent >>"$TMPDIR/rex-run/block_agent"
run close
check "close: never the agent's own pane" eval 'has "closed 0" && ! closed block:agent'
run wait block:agent
check "wait: refuses the agent's own pane" [ "$rc" = 2 ]

setup; run -r 'Started .* in' 'echo booting; sleep 0.3; echo "Started App in 1.2s"; sleep 5'
check "ready: returns once the line appears" eval '[ "$rc" = 0 ] && has "ready after" && has "Started App in 1.2s"'
check "ready: server pane left open" eval '! closed block:fake-1'
setup; run -r '(' true
check "ready: bad regex exits 2" eval '[ "$rc" = 2 ] && has "not a valid regex"'
setup; run -r 'never' 'echo done'
check "ready: a command that ends first reports its exit" eval '[ "$rc" = 0 ] && has "exit 0 in"'

setup; run -n 5 "head -c 20000 /dev/zero | tr '\\0' x"
check "long output capped" eval '[ "${#out}" -lt 12300 ] && has "…x"'

setup; unset REX_BLOCK; run true
check "outside Rex: refuses" eval '[ "$rc" = 2 ] && has "not running inside a Rex pane"'
setup; run --nope true
check "unknown option: exit 2" [ "$rc" = 2 ]
setup; run -C /no/such/dir true
check "missing directory: exit 2" [ "$rc" = 2 ]

setup; out=$(sh "$root/hooks/session-start.sh")
check "hook: note inside Rex" has "rex-run"
out=$(REX_BLOCK='' sh "$root/hooks/session-start.sh")
check "hook: silent outside Rex" [ -z "$out" ]

nudge() { out=$(printf '{"tool_input":{"command":"%s","description":"x"}}' "$1" | sh "$root/hooks/nudge.sh"); }
for c in './mvnw clean verify' 'cd shop && mvn test' 'gradle build' 'npm test' 'pnpm run test' 'docker compose build'; do
  setup; nudge "$c"; check "nudge: $c" has "rex-run"
done
for c in 'git status' 'ls mvn-notes' "rex-run './mvnw verify'" 'npm install'; do
  setup; nudge "$c"; check "no nudge: $c" [ -z "$out" ]
done
setup; out=$(printf '{"tool_input":{"command":"mvn test"}}' | REX_BLOCK='' sh "$root/hooks/nudge.sh")
check "nudge: silent outside Rex" [ -z "$out" ]
out=$(printf '{"tool_input":{"command":"mvn test"}}' | CC_REX_NUDGE=0 sh "$root/hooks/nudge.sh")
check "nudge: off with CC_REX_NUDGE=0" [ -z "$out" ]
setup; nudge 'npm test'; check "nudge: valid JSON" eval 'jq -e .hookSpecificOutput.additionalContext <<<"$out" >/dev/null'

echo; echo "$passed passed, $failed failed"
[ "$failed" = 0 ]
