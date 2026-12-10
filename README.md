# lumenparty

**English** · [Bahasa Indonesia](README.id.md)

**A Claude Code crew for Flutter, mobile and web apps, with shell hooks that
stop the agent before it pushes to `main`, prints a signing key or merges a
red pull request.**

16 subagents ("heroes") and 14 skills split the work: one writes the spec
from Figma, one builds the screen, one writes the edge-case tests, one
reviews payment code like an attacker. Underneath, plain bash hooks
("spells") check every Bash, Read, Edit and Write call and every SQL query
before it runs, and a queue keeps heavy builds from running in parallel. They cost no tokens, and when they cannot run they refuse
instead of letting the call through. Merges go through a gate that reads the
pull request live from GitHub.

[![GitHub release](https://img.shields.io/github/v/release/saimskywalker/lumenparty)](https://github.com/saimskywalker/lumenparty/releases)
[![CI](https://github.com/saimskywalker/lumenparty/actions/workflows/ci.yml/badge.svg)](https://github.com/saimskywalker/lumenparty/actions/workflows/ci.yml)
[![license: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Claude Code](https://img.shields.io/badge/Claude%20Code-%E2%89%A5%202.1.295-d97757)](https://docs.anthropic.com/en/docs/claude-code)
[![bash](https://img.shields.io/badge/bash-%E2%89%A5%203.2-4EAA25?logo=gnubash&logoColor=white)](#install)

![macOS](https://img.shields.io/badge/macOS-supported-black?logo=apple)
![Linux](https://img.shields.io/badge/Linux-supported-FCC624?logo=linux&logoColor=black)
![telemetry: none](https://img.shields.io/badge/telemetry-none-success)

![Protect answering eight commands: pushes to main in three forms, a secret file through a glob, an admin merge and a full test suite are denied; a queued test and a feature-branch push are allowed](https://raw.githubusercontent.com/saimskywalker/lumenparty/main/doc/images/protect.png)

<sub>Protect's real answers, in a project with the `flutter` preset on a
feature branch. Claude Code shows the agent the same reason text.</sub>

[Install](#install) · [What it does](#what-it-does) · [Configuration](#configuration) · [Your data](#your-data) · [Upgrading to 0.3](#upgrading-to-03) · [Contributing](#contributing)

## Install

Needs Claude Code 2.1.295 or later (for `"onFailure": "block"`, so a hook
that cannot run blocks the call), `jq`, `git`, `perl`, and `gh` for the merge
gate. macOS or Linux; Windows is not supported yet
([#9](https://github.com/saimskywalker/lumenparty/issues/9)).

**As a plugin** (recommended), inside Claude Code:

```
/plugin install lumenparty --marketplace saimskywalker/lumenparty
```

On an older Claude Code, add the marketplace first with
`/plugin marketplace add saimskywalker/lumenparty`, then run
`/plugin install lumenparty@lumenparty`. Then, in your app's folder, write the
project settings once and summon the crew:

```bash
lumenparty init flutter      # or: web | fullstack
```

```
Lumenparty, assemble!
```

Plugin agents and skills are namespaced (`lumenparty:noctis`).

**Without plugins**, a script install into one project:

```bash
git clone https://github.com/saimskywalker/lumenparty.git
./lumenparty/install.sh --preset flutter ~/code/my-app   # add --team to commit the crew
./lumenparty/uninstall.sh ~/code/my-app                  # removes it again
```

Personal by default: everything lands in `.claude/` and is hidden from git
through `.git/info/exclude`. With `--team`, the hooks go to
`.claude/settings.json` and nothing is hidden.

| Command | What it does | Exit code |
|---|---|:---:|
| `lumenparty init <preset>` | writes `.claude/wol/config.sh` for this project | `1` on an unknown preset |
| `lumenparty slow '<command>'` | runs a heavy command through the queue | the command's own; `126` when Protect refuses it, `124` at the time limit |
| `lumenparty gate <pr> [--report]` | checks every Crystal Gate condition | `0` only when the merge may go ahead |
| `lumenparty libra` | queue holder, heavy processes, free memory, recent Slow runs | `0` |
| `lumenparty awake start` / `rest` | keep the machine awake, then wind down after Laguna's run | `0` |
| `lumenparty models` | which model each hero runs on; `profile` / `set` change it | `1` on an unknown hero, model or profile |

With the plugin, `lumenparty` is on your `PATH`; after `install.sh` it is
`.claude/wol/bin/lumenparty`. `wol` is an alias.

## What it does

### Spells: the hooks

**Status:** ![blocks](https://img.shields.io/badge/-blocks-d73a4a) refuses the call ·
![note](https://img.shields.io/badge/-note-bf8700) tells the agent, does not refuse.

| Spell | Runs on | Status | Stops |
|---|---|:---:|---|
| **Protect** | every Bash call | ![blocks](https://img.shields.io/badge/-blocks-d73a4a) | local merges; pushes to `main`, `release/*` and other protected branches in any refspec form; mirror, `--all`, delete and wildcard pushes; production tags; `gh api` and `curl` merges and ref writes; `--admin`; deploys and store uploads (`firebase deploy`, `vercel --prod`, fastlane, `eas submit`, Gradle `publish*`...); reading secret files; full test suites; heavy commands outside the queue |
| **Shell** | Read, Edit and Write calls | ![blocks](https://img.shields.io/badge/-blocks-d73a4a) | signing keys, service accounts, store credentials, `.env*` (not `.env.example`), in any letter case |
| **Silence** | SQL MCP tools | ![blocks](https://img.shields.io/badge/-blocks-d73a4a) | anything but one SELECT / WITH / EXPLAIN / SHOW; writes, locks, sleeps, server file reads, session changes |
| **Mini** | Edit and Write on code files | ![note](https://img.shields.io/badge/-note-bf8700) ![blocks](https://img.shields.io/badge/-blocks-d73a4a) | a note past 300 lines; past 500, the edit is sent back. Only growth counts, measured against `HEAD` |
| **Slow** | `lumenparty slow` | queue | one heavy job at a time at low priority, up to 5 minutes of waiting for free memory, then a time limit (30 minutes by default) |

On a Bash call Protect takes about 0.1 s on an Apple silicon Mac; the gate
takes a few seconds because it asks GitHub.

**What Protect reads.** It judges what would really run, not the first word.
It splits a line into simple commands (`;`, `&&`, `||`, `|`, `&`, subshells,
`{ }`, `if` / `while`, `!`), removes quoting, lowercases the command name
(`GIT` runs git on macOS), and reads into `sh -c` / `bash -c` / `eval`,
`$(...)`, backticks, here-docs, here-strings, literal pipes and process
substitutions into a shell or `source`, `python -c` / `perl -e` / `node -e`,
`find -exec`, `trap`, `tmux`, `su -c`, aliases and `gh alias set` in the same
line, and `lumenparty slow`. It strips `env`, `sudo`, `nice`, `timeout`,
`xargs`, runners such as `bundle exec`, `npx` and `fvm`, and git's global
options, and it looks for git or gh behind any other wrapper (`arch`,
`script`, `setsid`). A glob is judged by the files it matches. A push that
names no branch is judged by where the checkout and git config would send
it. A command held in a variable cannot be read, so a line like that is
refused when it could push or merge.

**Known gaps.** It is a guard rail for an agent, not a sandbox. It does not see:

- a script file or project task that pushes or releases (`bash deploy.sh`,
  `make release`, `melos run release`);
- what a pipe into a shell carries when it is not a literal `echo`,
  `printf` or here-doc (`curl … | sh`);
- commands built at run time inside a program, aliases from your shell
  profile, `gh` aliases defined earlier, and Grep / Glob tool calls on secret
  files or recursive `grep -r` over the project.

Keep GitHub branch protection on as well.

### The Crystal Gate

Every `gh pr merge <N>` in a line goes to the gate. It opens only when all
of these hold, read live from GitHub: a token the Laguna skill wrote today
for this PR; the PR is `WOL_OWNER`'s and targets `WOL_BASE`; not a draft, no
`needs-human` label; mergeable with merge state `CLEAN` and up to date with
the base; every check green on the head commit; no unresolved review thread;
no CI, release or infra file; a `PASS` verdict for the head commit from each
reviewer the diff needs (Noctis for auth and payments, Terra for copy,
Shantotto for migrations).

Example report for a pull request opened by another account:

```
$ lumenparty gate 42 --report
✓ Laguna invoked for #42 today
✗ author is another-account, not WOL_OWNER
✓ base is main
✓ not a draft
✓ no needs-human label
✓ mergeable, no conflict
✓ merge state CLEAN
✓ all 8 checks green
✓ up to date with main
✓ no unresolved review thread
✗ touches CI, release or infra files: a human merges it
```

### Heroes

| Hero | Role | Model | Hands |
|---|---|---|---|
| **Bartz** | reads your design system and Figma, writes the spec builders follow | sonnet | read |
| **Zidane** | builds UI: Flutter widgets or web components, every state, every screen size | sonnet | edit |
| **Cloud** | builds backend: APIs, functions, migrations, dashboards | sonnet | edit |
| **Tidus** | happy, edge, worst and abuse scenarios; writes the missing tests | sonnet | edit tests |
| **Squall** | adversarial bug and crash review of a diff | opus | read |
| **Warrior of Light** | reads analyzer, type-checker and linter output; finds what they miss | sonnet | read |
| **Lightning** | reads failing CI, separates real failures from flakes | haiku | read |
| **Clive** | heals failing tests the honest way: never skips, never loosens | sonnet | edit |
| **Cecil** | dead code, and which files are worth refactoring | opus | read |
| **Vaan** | every issue and PR still waiting on someone's reply | haiku | read |
| **Terra** | copy in every language, store-listing and permission-prompt rules | sonnet | read |
| **Noctis** | security of auth, sessions, payments, IAP and webhooks, per PR | opus | read |
| **Firion** | whole-system security sweep: MASVS, OWASP Top 10, Firebase/Supabase rules | opus | read |
| **Y'shtola** | Crashlytics / Sentry triage: new crashes per version, mapped to file:line | sonnet | read |
| **Shantotto** | read-only database answers (aggregates only) and migration review | sonnet | read |
| **Luneth** | performance and analytics against your thresholds | sonnet | read |

Every reviewer ends with a `VERDICT: PASS | BLOCK | NEEDS-HUMAN` block
listing its findings, which the gate reads. The models above are the `balanced` profile. `lumenparty models profile
quality | economy | inherit` and `lumenparty models set squall sonnet` change
them per project. A model is `opus`, `sonnet`, `haiku`, `fable`, `inherit` or
a full id such as `claude-opus-5-5`. Per-hero models need the `install.sh`
setup; with the plugin you can put every subagent on one model with
`"env": {"CLAUDE_CODE_SUBAGENT_MODEL": "sonnet", "CLAUDE_CODE_SUBAGENT_MODEL_FORCE": "1"}`
in `.claude/settings.local.json` (Claude Code 2.1.257 or later).

### Skills

| Skill | Loads when |
|---|---|
| **Cosmos** | the summon, before any delegation, choosing which reviewers a diff needs |
| **Auron** | before writing code: reuse first, the never-cut list, 300 / 500 line limits |
| **Lulu** | before builds and tests: the Slow queue, no full suites locally |
| **Ignis** | commits, rebases, PR bodies: one PR per feature, never merge |
| **Rikku** | CI is red |
| **Relm** | Figma to Flutter or web, with a call budget |
| **Rosa** | any UI change: semantics, contrast, text scale, focus, touch targets |
| **Ashe** | before a store submission: App Store and Google Play checklist |
| **Cid** | releases: everything prepared, then it stops for you |
| **Aerith** | the morning check: crashes, performance and data in one summary |
| **Laguna** | the midnight run: finish, wait for green CI, merge through the gate, rest |
| **Yuna** | the handoff before you clear context |
| **Steiner** | a leak or breach: contain, rotate, revoke, verify, record |
| **Lunafreya** | "what is waiting on whom": a recap or standup draft, never sent for you |

Say it like this: `Cosmos, send Noctis to review PR #12`, `Cid, prepare
release 2.3.0`, `Laguna, finish PR #12 and rest`.

## Configuration

Everything lives in `.claude/wol/config.sh`, a bash file that
`lumenparty init` copies from [wol/config.sh](wol/config.sh) (every key is
commented there) plus your preset. Commit it to share the rules with your
team. The built-in release and secret rules apply on top of it, so an
older config still gets them. For example:

```bash
WOL_PROTECTED='main|release/[^[:space:]:]*'          # pushes refused
WOL_BLOCK_LOCAL='cargo[[:space:]]+(build|test)'       # runs in CI only
WOL_SECRET_FILES='\.env\.staging$|config/secrets/'    # never read or copied
WOL_LOC_HARD=400                                      # Mini sends an edit back past this
```

With these lines, `git push origin release/2.1`, `cargo test` and
`cat config/secrets/stripe.txt` are refused, `git push origin develop` is
allowed, and `touch .claude/wol/allow-local` lets `cargo test` run on this
machine.

## Your data

- **No telemetry.** The hooks and commands talk to nothing but GitHub, and
  only through `gh`: `lumenparty init` and `install.sh` ask for your login
  once to fill in `WOL_OWNER`, and the gate reads the pull request it is
  asked to merge. Every `gh` call is cut off after 4 seconds
  (`WOL_GH_TIMEOUT`). A test fails if another network client is added.
- **What the hooks read.** The tool call Claude Code hands them (the
  command, file path or SQL), your config, and `git config` for aliases and
  push settings. Not the transcript. From the environment only
  `CLAUDE_PROJECT_DIR`, `HOME` (to expand `~`) and `GH_REPO` / `GH_HOST`
  (which repository a merge targets). Protect, Shell and Silence write no
  file; a test checks that.
- **What is written.** Only inside your project: `.claude/` and, for the
  personal install, `.git/info/exclude`. `install.sh` keeps a copy of your
  settings file as `.claude/settings.local.json.wol-backup`; it is hidden
  from git like the rest and `uninstall.sh` deletes it.
- **`slow.log` keeps full command lines** in `.claude/wol/slow.log`, so a
  token you put on a queued command line ends up there. The folder's
  `.gitignore` keeps it out of commits.
- **The benchmark** (`bench/run.sh`) runs real Claude Code sessions and
  spends money; `--dry` makes no calls. Its report has no paths or user
  names, only scores and costs.

Report a hole privately, as [SECURITY.md](SECURITY.md) describes.

## Upgrading to 0.3

Your `config.sh`, hero models and state are kept. What changed:

- **Protect refuses more.** Lines that 0.2 let through and that could reach
  a protected branch, a secret or an unchecked merge are now denied. The ones
  you may meet in normal work: `git checkout main && git push` (a push with
  no branch name after a checkout, `cd` or `git -C`; name the branch),
  `git push` when git config would send it to a protected branch
  (`remote.*.push`, `remote.*.mirror`, `push.default=matching`, or
  `upstream` with a protected upstream), and `cat` with a glob that matches
  a secret file.
- **Silence allows one statement**: `select 1; select 2` is refused, a
  trailing `;` is fine.
- **`install.sh` users:** run `install.sh` again. The tokenizer moved to
  `.claude/wol/lib/unwrap.pl` and the shared code to `.claude/wol/lib/common.sh`;
  the old `lib.sh` and `spells/unwrap.sh` are removed.

Details in the [CHANGELOG](CHANGELOG.md).

## Contributing

Presets, deploy and store commands for Protect, test cases and hero
prompts are all welcome, and you do not need to know the whole crew to
start: each issue below names the files to change and how to tell you are
done.

[![good first issue](https://img.shields.io/github/issues/saimskywalker/lumenparty/good%20first%20issue?label=good%20first%20issue&color=7057ff)](https://github.com/saimskywalker/lumenparty/issues?q=is%3Aopen+label%3A%22good+first+issue%22+label%3Aaccepted)
[![help wanted](https://img.shields.io/github/issues/saimskywalker/lumenparty/help%20wanted?label=help%20wanted&color=008672)](https://github.com/saimskywalker/lumenparty/issues?q=is%3Aopen+label%3A%22help+wanted%22+label%3Aaccepted)
[![spells](https://img.shields.io/github/issues/saimskywalker/lumenparty/spells?label=spells&color=fbca04)](https://github.com/saimskywalker/lumenparty/issues?q=is%3Aopen+label%3Aspells+label%3Aaccepted)
[![preset](https://img.shields.io/github/issues/saimskywalker/lumenparty/preset?label=preset&color=5319e7)](https://github.com/saimskywalker/lumenparty/issues?q=is%3Aopen+label%3Apreset+label%3Aaccepted)

A benchmark run helps too: `bench/run.sh --dry` checks the plumbing for
free, `bench/run.sh --runs 3` runs real sessions and prints the cost, and
[the results form](https://github.com/saimskywalker/lumenparty/issues/new?template=benchmark.yml)
takes the table. No numbers are published until they come from runs like
yours ([bench/README.md](bench/README.md)).

### Pick something

| Label | What it means |
|---|---|
| `good first issue` | Small and self-contained, with the files to touch and a "Done when" list. |
| `help wanted` | Bigger, or needs background in one stack. Ask in the issue if anything is unclear. |
| `spells` | The hooks. Every change comes with a line in `tests/cases.txt`. |
| `preset` | A config preset for a stack (React Native, native iOS / Android...). |
| `accepted` | Ready to work on. A pull request must close an issue with this label. |

A bypass of Protect, Shell or Silence is a security report, not an issue:
see [SECURITY.md](SECURITY.md).

### Make the change

```bash
git clone https://github.com/<you>/lumenparty && cd lumenparty
jq -n --arg c 'git push origin main' '{tool_input:{command:$c}}' | wol/spells/protect.sh   # one decision
tests/run.sh                                                                               # every decision
```

[AGENTS.md](AGENTS.md) lists the full set of checks CI runs and the layout.

### What a pull request needs

The `PR rules` check enforces these:

- **`Closes #N`** pointing at an `accepted` issue, one issue per pull request.
- **A test** for every change to `bin/`, `hooks/`, the `.sh`, `.pl` and
  `.json` files in `wol/`, `install.sh`, `uninstall.sh` or a benchmark
  check. A bug fix comes with a test that fails without it.
- **At most 400 changed lines**, and no new `# shellcheck disable` or
  `.shellcheckrc`.
- **At most 2 open pull requests** per person.
- **AI use is fine.** Name the tool and model in the template's "AI use"
  section, write the description yourself, and understand every line you
  submit. [CONTRIBUTING.md](CONTRIBUTING.md) has the details.

### What you can expect

A reply on new issues and pull requests within 3 days, and a review within
7 days of the checks going green. If that slips, a comment pinging the
maintainer is welcome.

## Credits and trademarks

Auron's laziness ladder is adapted from
[ponytail](https://github.com/DietrichGebert/ponytail) (MIT); its licence
notice is in [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md). Thanks to
[@jaanya0502-glitch](https://github.com/jaanya0502-glitch) for the first
Indonesian translation of this README.

Fan-made and unofficial. FINAL FANTASY and its characters are trademarks of
Square Enix, which is not affiliated with and does not endorse this project;
the names are used only as role labels and no game assets are included.
Claude and Claude Code are trademarks of Anthropic.

## License

MIT © saimskywalker. See [LICENSE](LICENSE).
