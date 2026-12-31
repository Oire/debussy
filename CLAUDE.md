# CLAUDE.md

Guidance for Claude Code working inside the **debussy** repo.

## What this repo is

A Claude Code **plugin marketplace** and the source of truth for the Oire Claude
Code customizations. Features ship as plugins under `plugins/`, listed in
`.claude-plugin/marketplace.json`. The convention hooks also have a manual
install path (file copy into `~/.claude/hooks` + `settings.json` wiring) for
people who want the PowerShell runners or always-on use without enabling a
plugin.

**Everything in debussy is public**: code, docs, changelog, and commit
messages alike, and once pushed it is cached, forked, and indexed. Only
general-purpose plugins that help anyone belong here. Internal tooling, client
work, and anything whose value is a private method stay out, and so do their
names: nothing here refers to private repositories, clients, or projects. When
something is adapted from private work, describe what it does, not where it came
from, and ask the user which parts may be published before porting any of it.

## Layout

- `.claude-plugin/marketplace.json` — marketplace manifest; lists every plugin.
- `plugins/<name>/` — one plugin each. Every plugin has
  `.claude-plugin/plugin.json` and auto-discovers `agents/`, `commands/`,
  `skills/`, and `hooks/hooks.json` beneath it.
  - `planning` — brainstorm, plan-make, plan-review, plan-exec (with its
    review workflow in `skills/plan-exec/workflows/`).
  - `review` — project-analyst (Nigel, with per-stack checklists in
    `references/project-analyst/`) + project-audit (with its Nigel and
    Codex-verify workflows).
  - `write-manual` — the manual-writing pipeline.
  - `dotnet-tools` — the .NET style corrector.
  - `conventions` — the convention hooks (+ their `hooks/hooks.json`).
- `statusline/` — the screen-reader status line, `statusline.sh` (jq) and
  `statusline.ps1` (Windows, no jq). Not a plugin: a plugin can't set
  `statusLine`, so it installs by file copy like the manual hooks.
- `settings/` — `settings.{windows,unix}.example.json` for the manual hook
  and status line path.
- `tests/` — the hook suites (`.sh` + `.ps1` per cross-platform runner), the
  shared case tables in `cases/`, and `validate-repo.py` for repo structure.
  Run them before committing; see `tests/README.md`.
- `.github/workflows/ci.yml` — runs all of the above on Linux, macOS, and
  Windows, plus a no-`jq` Linux run and PowerShell 5.1 on Windows.
- `docs/` — design notes (`marketplace-plan.md`).
- `install.* / sync.* / uninstall.*` — helpers for the manual path only
  (copy `plugins/conventions/hooks` ↔ `~/.claude/hooks` and `statusline/` ↔
  `~/.claude/statusline`). Features install via `/plugin`, not these scripts.

## Conventions this repo enforces (on itself)

debussy is developed with its own `conventions` plugin enabled, so this repo
obeys its own rules. Three will bite you while editing:

1. **American English everywhere** — the `check-american-english` hook blocks
   `Write`/`Edit` containing non-American spellings.
2. **No null-device redirects** (Windows) — `check-no-null-redirect` blocks
   `Bash`/`PowerShell` commands containing `/dev/null`, `>nul`, etc. Redirect to
   a real file, drop it, or close a descriptor with `2>&-`.
3. **No git writes that destroy work** — `check-git-guard` blocks bare force
   /deleting/mirroring `push`, `rebase -i`, `reset --hard`, `restore`,
   destructive `checkout`, `clean -f`, bulk staging, and `git mv`/`git rm`.
   Staging named paths, committing, amending, a non-interactive `rebase`, and a
   plain or `--force-with-lease` `push` are allowed. See the Git section.

### Authoring gotchas (important)

These hooks match on **content**, so they cannot tell prose from quotation:

- Documentation that *quotes* a non-American spelling trips the English hook.
  Describe the spelling family instead of spelling it out, assemble it from
  fragments, or toggle with `/hooks` while authoring.
- A `Bash`/`PowerShell` command that *contains* `/dev/null` (e.g. a script you're
  writing) trips the null hook. Author such files with the `Write` tool (the
  hook only matches `Bash|PowerShell`), or use `2>&-`.

## When to stop and ask

Keep going without asking through reading, editing, running the suites, and
committing verified work. Stop and ask when:

- a change would flip a hook's verdict on an existing case in `tests/cases/`;
  that is a policy change, not a fix;
- a plugin's behavior would change for the people who install it in a way the
  request did not cover (git behavior, what a skill asks, what it writes where);
- a suite fails and the fix is outside what you were asked to change;
- it is unclear which plugin a new component belongs to.

## Editing rules

- **Keep shared skill files identical.** Plugins install independently, so
  `references/settings.md` and `references/git.md` ship in plan-exec,
  project-audit, and write-manual; `references/manual-review.md` in plan-exec
  and write-manual; `scripts/run-codex.sh` in plan-exec and project-audit.
  Change one, copy it to the others; `validate-repo.py` fails on drift.
- **Keep the two American-English runners in sync.** The `.sh` word map is
  generated from the `.ps1`; if you change spellings, update
  `plugins/conventions/hooks/cross-platform/check-american-english.ps1` and
  regenerate the `.sh` map (procedure in that directory's `README.md`), or edit
  both identically.
- **Add hook test cases to the table, not the suite.** A cross-platform hook's
  two runners share `tests/cases/*.tsv`; editing one suite covers one runner
  and starts the drift the tables exist to prevent.
- **Copy skills wholesale.** A skill is its whole `SKILL.md` + `references/` +
  `scripts/` tree, not just the `SKILL.md`.
- **Respect the windows-only vs cross-platform hook split.** A hook that only
  makes sense on Windows lives in `windows-only/` and gets no `.sh`; the plugin
  `hooks.json` only auto-wires cross-platform hooks (it can't branch on OS).
- **Don't auto-edit `~/.claude/settings.json`.** Wiring hooks manually is a
  deliberate step; the install scripts copy files but never touch settings.
- **New artifact?** Decide which plugin it belongs to (by cohesion), drop it
  under that plugin's `agents/`/`commands/`/`skills/`, and add the plugin to
  `marketplace.json` if it's new. Faithful extraction: copy verbatim and flag,
  rather than silently rewrite, any origin-project references in comments.

## Plugin authoring notes

- **Use `${CLAUDE_PLUGIN_ROOT}`** for in-plugin script/reference paths in
  SKILL.md, commands, and prompts — never `~/.claude/...`. The plugin framework
  text-substitutes it to the install location; hardcoded home paths break for
  anyone who installs the plugin. User-writable state goes under
  `${CLAUDE_PLUGIN_DATA}`; project-relative paths (e.g. `.claude/…`,
  `docs/plans/…`) stay as-is (they resolve in the user's working repo).
- **Version each plugin independently** in its `plugin.json` (semver: patch =
  fix, minor = new component, major = breaking). The marketplace has its own
  version in `metadata`.
- **Cross-references** use the plugin prefix: `/planning:plan-make`,
  `/planning:plan-exec`, `review:project-analyst`, etc.
- **Write for Claude 5 models.** Say what done looks like and when to stop and
  ask; give judgment with its reason instead of absolute rules; state things
  once, without capitals or CRITICAL/MUST for emphasis; leave out what any
  capable engineer already knows and keep what is specific to Oire or the
  project. Agent descriptions load into every session, so keep them to a few
  lines with no examples.
- **Workflows ship inside the skill** that runs them
  (`skills/<name>/workflows/*.js`), and the skill calls the Workflow tool with
  `scriptPath` under `${CLAUDE_PLUGIN_ROOT}`, with a plain Agent fallback. A
  script cannot read files, so the skill resolves the prompts and passes them in
  `args`; prompt text stays in `references/` where projects can override it.
- **User settings** for the git-writing skills live in `.claude/debussy.json`
  (project) or `~/.claude/debussy.json` (user); `references/settings.md`
  defines the keys.

### Known Claude Code limitations (manage expectations)

- Skills under `skills/*/SKILL.md` don't appear in the `/` autocomplete dropdown
  — only `commands/*.md` do. Skills are still invocable by full name
  (`/planning:plan-exec`) or natural-language intent.
- A plugin `hooks.json` can't branch on OS (hence `check-no-null-redirect` stays
  Windows-only and unwired in the conventions plugin).

## The planning trio

`plan-make` (command, writes a plan to `docs/plans/` on a fresh branch cut
from the base branch and commits it) → `plan-review` (agent, vets it read-only)
→ `plan-exec` (skill, executes it task by task with a commit per task, reviews
the result, and opens a pull request). All in the `planning` plugin, sharing
the `docs/plans/<number>-<task>.md` scheme. A plan may also be in OireMark
(`.om`); `skills/plan-exec/references/plan-formats.md` maps the two notations.
`brainstorm` is the design step that precedes them.

## Git

**You may stage, commit, rebase, and push; you may not destroy.** The dividing
line is whether the user can undo it: a local commit comes back with
`git reset --soft HEAD~1`, a pushed commit comes back with a revert, and a
rebase comes back with `git reset --hard ORIG_HEAD`, while a bare force-push or
a `reset --hard` on unsaved work does not.

Allowed, and expected as the last step of finished work:

- `git add <paths>` — **named paths only.** Never `-A`, `.`, or `--all`, and
  never `commit -a`. The reason committing is safe to delegate is that you
  looked at every file going in; a sweeping add throws that away and quietly
  stages scratch output or something with a secret in it.
- `git commit` — at a **completed, verified** task boundary, not mid-exploration
  and not on a broken tree. One logical change per commit. Report the message
  and the file list in your reply so the user can review without digging.
- `git commit --amend` — to fix a commit that hasn't been pushed, or one you are
  about to re-push with a lease. Say what you changed about it.
- `git push` — a plain push of commits you made. It only adds to the remote, and
  a bad commit is undone with a revert. Say what you pushed and where.
- `git rebase <upstream>` / `--onto` / `--continue` / `--abort` / `--skip` — for
  stacked branches whose parent moved. Run `git fetch` first, and if it stops on
  a conflict, resolve it or `--abort`; never leave the repo mid-rebase.
- `git push --force-with-lease` — **only** to re-push a branch you just rebased
  or amended, and only after a `git fetch` you can account for. The lease is the
  whole safety argument: it refuses when the remote moved. Prefer
  `--force-with-lease --force-if-includes` when git 2.30+ is available.
- If the work is substantial and the user hasn't seen it yet, ask before
  committing or pushing rather than after. The same goes before rebasing a
  branch that is already published.

Never, at any point:

- **`git push --force` / `-f`** (bare, without a lease), **`--delete` / `-d`,
  `--mirror`, `--prune`, `+refspec`** — these overwrite or delete published
  history without checking it first, which nothing local brings back. A
  colleague's commit pushed a minute ago is gone.
- **`git rebase -i` / `--interactive`** — it waits on a todo editor this harness
  can't drive, so it hangs instead of working. For a squash or a reword, say
  what you'd have done and let the user run it.
- **`git reset --hard`, `git restore`, `git checkout -- <path>`, `git clean -f`**
  — these discard work with nothing to recover it from. `git reset --soft` and
  plain branch `checkout` are fine. `git reset --hard ORIG_HEAD` is how the
  *user* undoes a rebase you ran; tell them the command, don't run it.
- **`git mv` / `git rm`** — use plain `mv` / `rm` / rename (or `Move-Item` /
  `Remove-Item`) so file operations aren't coupled to git's index.

`check-git-guard` enforces all of this, but don't lean on the hook — it matches
command text, not intent.

Commit messages are not covered by `check-american-english` (it matches
`Write`/`Edit`, not `Bash`), so mind the spelling yourself.
