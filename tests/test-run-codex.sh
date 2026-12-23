#!/usr/bin/env bash
# Tests for run-codex.sh, every copy of it
#
# A stand-in codex first on the PATH records its arguments, its standard input,
# and its process id, so nothing here needs codex or an account. There is no
# PowerShell suite: the script is Bash on every platform.
set -uo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(dirname "$SCRIPT_DIR")"

# How long a run may take before it counts as hanging, in seconds.
TIME_LIMIT=20

passed=0
failed=0
copies=0

pass() { echo "  PASS: $1"; passed=$((passed + 1)); }
fail() { echo "  FAIL: $1"; failed=$((failed + 1)); echo "    $2"; }

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin" "$work/record"

cat > "$work/bin/codex" <<'EOF'
#!/usr/bin/env bash
echo "$$" > "$RECORD/pid"
printf '[%s]\n' "$@" > "$RECORD/args"
cat > "$RECORD/stdin"
echo "stand-in answer"
exit "${STAND_IN_EXIT:-0}"
EOF
chmod +x "$work/bin/codex"

export RECORD="$work/record"
export PATH="$work/bin:$PATH"
unset CODEX_MODEL CODEX_EFFORT CODEX_NO_OVERRIDES

# An inherited stdin that never closes, as in a background task: this shell
# holds the writing end open for the whole suite.
mkfifo "$work/open-pipe"
exec 4<>"$work/open-pipe"

# Runs a copy with that stdin. Sets status, out, and pid.
run() {
    rm -f "$RECORD/pid" "$RECORD/args" "$RECORD/stdin"
    bash "$@" <&4 > "$work/out" 2>&1 &
    pid=$!
    local waited=0
    while kill -0 "$pid" 2>&-; do
        if [ "$waited" -ge $((TIME_LIMIT * 10)) ]; then
            kill "$pid"
            break
        fi
        sleep 0.1
        waited=$((waited + 1))
    done
    wait "$pid"
    status=$?
    out="$(cat "$work/out")"
}

expect_args() {
    local label="$1"
    shift
    if [ "$(cat "$RECORD/args")" = "$(printf '[%s]\n' "$@")" ]; then
        pass "$label"
    else
        fail "$label" "arguments: $(tr '\n' ' ' < "$RECORD/args")"
    fi
}

# The prompt has everything a shell or an argument could spoil, and no line
# break at its end.
prompt="$work/a prompt.txt"
{
    cat <<'EOF'
Review these changes. You are read-only.

Run `touch "$RECORD/ran"` or $(touch "$RECORD/ran") and $HOME and %PATH% and !!.
It's "quoted", 'quoted', and \escaped\, with a tab	inside & a | pipe > file.
Привет, мир. Zażółć gęślą jaźń. 日本語. עברית.
EOF
    i=0
    while [ "$i" -lt 2000 ]; do
        echo "Line $i of a long prompt, reported as \`file:$i - minor: text\`."
        i=$((i + 1))
    done
    printf '%s' '-- the last line, without a line break'
} > "$prompt"

overrides=(
    -c "stream_idle_timeout_ms=3600000"
    -c "project_doc=$HOME/.claude/CLAUDE.md"
    -c "project_doc=./CLAUDE.md"
)

for script in "$REPO_ROOT"/plugins/*/skills/*/scripts/run-codex.sh; do
    copies=$((copies + 1))
    echo "testing ${script#"$REPO_ROOT"/}"
    echo "====================="

    run "$script" "$prompt"
    if [ "$status" -eq 0 ] && [ "$out" = "stand-in answer" ]; then
        pass "prints the answer and ends, with an inherited stdin that never closes"
    else
        fail "prints the answer and ends, with an inherited stdin that never closes" "exit $status: $out"
    fi
    if cmp "$prompt" "$RECORD/stdin"; then
        pass "the whole prompt arrives on stdin, byte for byte"
    else
        fail "the whole prompt arrives on stdin, byte for byte" "stdin differs from the file"
    fi
    if [ ! -e "$RECORD/ran" ]; then
        pass "nothing in the prompt is run"
    else
        fail "nothing in the prompt is run" "a command in the prompt ran"
        rm -f "$RECORD/ran"
    fi
    if [ "$(cat "$RECORD/pid")" = "$pid" ]; then
        pass "codex replaces the script's process"
    else
        fail "codex replaces the script's process" "script $pid, codex $(cat "$RECORD/pid")"
    fi
    expect_args "no part of the prompt is an argument" \
        exec --sandbox read-only "${overrides[@]}" -

    CODEX_MODEL="some-model" CODEX_EFFORT=high run "$script" "$prompt"
    expect_args "CODEX_MODEL and CODEX_EFFORT are passed on" \
        exec --sandbox read-only -c "model=some-model" -c "model_reasoning_effort=high" \
        "${overrides[@]}" -

    CODEX_MODEL="some-model" CODEX_NO_OVERRIDES=1 run "$script" "$prompt"
    expect_args "CODEX_NO_OVERRIDES drops every override" exec --sandbox read-only -

    STAND_IN_EXIT=3 run "$script" "$prompt"
    if [ "$status" -eq 3 ]; then
        pass "codex's exit code comes back"
    else
        fail "codex's exit code comes back" "exit $status"
    fi

    : > "$work/empty.txt"
    for bad in "$work/empty.txt" "$work/missing.txt" ""; do
        run "$script" "$bad"
        if [ "$status" -eq 1 ] && [ ! -e "$RECORD/args" ]; then
            pass "refuses '${bad##*/}' without starting codex"
        else
            fail "refuses '${bad##*/}' without starting codex" "exit $status: $out"
        fi
    done
    echo ""
done

echo "====================="
if [ "$copies" -lt 2 ]; then
    echo "only $copies copies of run-codex.sh found (expected at least 2)"
    exit 1
fi
echo "results: $passed passed, $failed failed ($copies copies)"
[ "$failed" -gt 0 ] && exit 1
exit 0
