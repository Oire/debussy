#!/bin/bash
# run a read-only codex review and print its response
# usage: run-codex.sh <prompt-file>
# shipped identically by plan-exec and project-audit; validate-repo.py keeps them in sync.
#
# the prompt comes from a file, never from the command line: review prompts
# contain backticks (the report format is `file:line - severity: ...`), and a
# prompt pasted into a double-quoted argument would have them run as command
# substitutions before codex saw it. write the file with the Write tool, not
# echo or an unquoted heredoc, which expand them at write time.
#
# codex gets the file on stdin, never as an argument: on Windows the way to
# codex can lead through a batch file (it does with Volta), and cmd.exe drops
# everything after an argument's first line break. codex then answers the first
# line alone and still exits with 0.
#
# environment:
#   CODEX_MODEL         model to use (default: whatever codex picks from its
#                       config.toml, else its own default)
#   CODEX_EFFORT        reasoning effort (default: likewise)
#   CODEX_NO_OVERRIDES  set to 1 to pass no -c overrides at all, for codex
#                       proxies and wrappers that reject them

set -e

prompt_file="$1"
if [ -z "$prompt_file" ] || [ ! -s "$prompt_file" ]; then
    echo "error: usage: run-codex.sh <prompt-file> (the file must exist and not be empty)" >&2
    exit 1
fi

args=(exec --sandbox read-only)
if [ "${CODEX_NO_OVERRIDES:-}" != 1 ]; then
    if [ -n "${CODEX_MODEL:-}" ]; then
        args+=(-c "model=$CODEX_MODEL")
    fi
    if [ -n "${CODEX_EFFORT:-}" ]; then
        args+=(-c "model_reasoning_effort=$CODEX_EFFORT")
    fi
    args+=(
        -c "stream_idle_timeout_ms=3600000"
        -c "project_doc=$HOME/.claude/CLAUDE.md"
        -c "project_doc=./CLAUDE.md"
    )
fi

# "-" makes codex read the whole prompt from stdin. the redirection also keeps
# it off the inherited stdin, a pipe that may never close (a background task,
# CI) and would block it forever; a file always ends. exec replaces this shell,
# so stopping the task stops codex itself.
exec codex "${args[@]}" - < "$prompt_file"
