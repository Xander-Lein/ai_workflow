# AI Workflow for Cursor

User-level delivery of skills, rules, and hooks for agent-driven development. Slash menu entries are the skill folder names. There is no `.cursor/commands/` copy: that duplicated every `/do-*` item.

## Layout (this repo)

```text
ai_workflow/
├── .cursor/              # synced to the user profile (see below)
├── install_and_autosync/ # install + daily git pull → sync
├── LICENSE
└── README.md
```

## Install (recommended)

### Windows

From a clone of this repo:

```powershell
.\install_and_autosync\install.ps1
```

For a visible log window that stays open after completion, double-click:

```text
install_and_autosync\install.cmd
```

The `.cmd` launcher runs PowerShell, prints the installation path, sync result, and scheduled-task status, then pauses so the result remains visible. The PowerShell script itself installs to `%USERPROFILE%\workflow_autoupdate\`, writes `config.ps1`, synchronizes `.cursor` once, and registers **Task Scheduler** job `AIWorkflowCursorSync` (daily 06:00).

Manual sync with visible output: `<user-home>\workflow_autoupdate\sync.cmd`

Manual sync without a pause: `<user-home>\workflow_autoupdate\sync.ps1`

### Linux

```bash
chmod +x install_and_autosync/install.sh install_and_autosync/sync.sh
./install_and_autosync/install.sh
```

Installs `~/workflow_autoupdate/`, performs the first sync, and creates a **cron** entry (06:00). The installer prints the installation path, sync result, and cron status.

### Sync target

```
Windows: `<user-home>\.cursor\`
Linux:   ~/.cursor/
```

Contents come from this repo's `.cursor/` (robocopy/rsync). Existing `hooks.json` is kept unless you pass `-OverwriteHooksJson` on Windows.

**Project repos** still use their own `.cursor/hooks.json` and project-only skills. User-level skills apply globally; project skills merge per Cursor discovery rules.

## Slash skills

| Command | Role |
|---------|------|
| `/do-ask-questions` | Requirements + risk before code |
| `/do-new-feature` | Spec → TDD → docs → verification |
| `/do-review` | Diff review |
| `/do-branch-to-dev` | Feature → **dev** (GitLab first, else GitHub) |
| `/do-dev-to-prod` | **dev** → **master/main** (template; override in host) |

### Запланировано (domain packs)

| Command | Skill | Note |
|---------|--------|------|
| `/consider-ux_ui` | `consider-ux_ui` | UX/UI — stub in git |
| `/consider-analytics` | `consider-analytics` | Analytics — stub |
| `/consider-system_design` | `consider-system_design` | Architecture — stub |
| `/consider-development` | `consider-development` | Backend / frontend / devops — stub references |

При вызове агент должен учитывать знания из соответствующего skill по мере заполнения; пока контент TBD — связка с `/do-new-feature` или `/do-ask-questions`.

Shared helpers (no slash): `classify-change`, `code-review`, `tdd`, `worktree-isolation` — см. [`.cursor/skills/README.md`](.cursor/skills/README.md).

## Hooks

Under `.cursor/hooks/` — see [`.cursor/hooks/README.md`](.cursor/hooks/README.md). Example user wiring: [`.cursor/hooks/hooks.json.example`](.cursor/hooks/hooks.json.example). The docs hook command is the profile script:

```text
python -c "import os,runpy; runpy.run_path(os.path.join(os.path.expanduser('~'), '.cursor', 'hooks', 'update_docs_precommit.py'), run_name='__main__')"
```

Hook commands determine the home directory at runtime with Python
`os.path.expanduser('~')`, so the same example works on Windows and Linux.

A project `hooks.json` must not add another docs hook. Put repo rules in `scripts/docs_precommit_policy.py` (copy [`scripts/docs_precommit_policy.example.py`](scripts/docs_precommit_policy.example.py)). If the repo has `docs/testing-and-ci.md`, that file is the default CI doc.

Tests: `py -m pytest .cursor/hooks/tests -q`

## Definition of Done

Acceptance criteria met, relevant tests green, docs staged when hooks are enabled, no false "done" without checks.

## Attribution

Skills derived from [mattpocock/skills](https://github.com/mattpocock/skills) (MIT) where noted in skill headers.