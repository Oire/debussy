# Plan formats

A plan is written in Markdown (`.md`) or in [OireMark](https://github.com/OireMark/om-spec) (`.om`). The file extension says which. Both have the same sections in the same order; only the notation differs:

- title: `# Title` in Markdown, `h1. Title` in OireMark
- section: `## Overview`, `h2. Overview`
- task: `### Task N: ...` or `### Iteration N: ...`, `h3. Task N: ...` or `h3. Iteration N: ...`
- the Files and Steps headings: `#### Steps`, `h4. Steps`
- open item: `- [ ] text`, `* [ ] text`
- done item: `- [x] text`, `* [x] text`

Wherever a debussy skill or prompt names the Markdown form, the OireMark form counts just the same in an `.om` plan.

OireMark allows extra spaces and tabs after the marker and inside the box, so `*  [   ] text` is open and `* [ x ] text` is done. Count them, and write the plain form when you tick one.

## Writing OireMark

Read this before you edit an `.om` plan. A parser stops at the first error, so a slip can make the whole plan unreadable.

- **One line per paragraph and per item.** A line break in the source is a visible line break, so never wrap long lines. Indentation means nothing.
- **A list ends at a blank line.** A nested item repeats the marker: `** text` under `* text`. An item cannot hold several paragraphs.
- **Heading:** `h2. ` at the start of the line, followed by the text.
- **Bold** is `*text*`, italic `_text_`, code `` `text` ``.
- **Link:** `[text]:https://example.com`, or `[text]:[name]` with a line `name: https://example.com` in the `[links]` block. That block stays at the end of the file: new sections go before it.
- **Code block:** `[code php]` and `[/code]`, each alone on its line, or a backtick fence.
- **Tags in prose.** Names in square brackets such as `[note]`, `[code]`, `[links]`, or `[table]` are block tags, and one in the middle of a line is an error. Put it in a code span when you only mention it.
- **Literal characters.** A backslash before a punctuation character makes it plain text: `\*`, `\[`.

## Reviewing an OireMark plan by hand

PlanCake shows Markdown only. Do not open an `.om` plan in it, and do not use `plancake list` or `plancake check` on one: give the user the path, and search the file for the note markers yourself. Otherwise follow `manual-review.md`.

## OireMark template

The same plan as the Markdown template in `/planning:plan-make`, whose explanations apply here too:

```
[meta]
lang: en
title: <Plan title>
task-label: Done
[/meta]

h1. <Plan title>

h2. Overview

What changes, what problem it solves, and how it fits the existing system.

h2. Done when

* [ ] <observable outcome, e.g. "a registered user can log in with email and password">
* [ ] <another outcome>
* [ ] All validation commands pass

h2. Validation commands

* build: `<command>`
* test: `<command>`
* lint or format check: `<command, if the project has one>`
* e2e: `<command, if the project has e2e tests>`

h2. Context

* files and components involved
* patterns to follow (with a file that shows each)
* dependencies

h2. Development approach

* <the same points as in the Markdown template>

h2. Implementation steps

h3. Task 1: <what this task accomplishes, specifically>

h4. Files

* Create: `path/to/new_file`
* Modify: `path/to/existing`

h4. Steps

* [ ] <specific change, naming the file>
* [ ] <specific change>
* [ ] Tests for <behavior>: success cases
* [ ] Tests for <behavior>: error and edge cases
* [ ] Validation commands pass

h3. Task N: Update documentation

h4. Steps

* [ ] README, if users will do anything differently
* [ ] CLAUDE.md, if the change sets a pattern or gotcha the next agent needs

h2. Technical details

Data structures, formats, and processing flow, where the tasks need them.

h2. Post-completion

Things outside this codebase, with no task boxes: manual and accessibility testing, changes needed in consuming projects, deployment configuration.
```

Set `lang` to the language of the plan, and `task-label` to the word for "done" in that language: a screen reader reads it as the name of every task box. Leave out the `[links]` block when no link needs it.
