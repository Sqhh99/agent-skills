# Agent Skills (`agents/`)

The `agent-skills` repository provides **project-agnostic, stack-agnostic, and
agent-agnostic** workflow skills, always-on rules, starter templates, and helper scripts.
Its root contains this README, [`RULES.md`](RULES.md), `skills/`, `templates/`, and
`scripts/`. The examples below use `agents/` as the host project's skill directory.

All repository-specific facts—architecture, build/test commands, coding conventions,
release manifests, and record overrides—belong in the host's root `AGENTS.md`
so `agents/` stays portable.

---

## Rule precedence & cross-agent alignment

Different coding agents read different entry files (`AGENTS.md`, `CLAUDE.md`, IDE rule
files, etc.). To prevent conflicting instructions:

1. **Keep one canonical repository guide: `AGENTS.md`.** Put all project-specific rules,
   commands, and skill overrides there.
2. **Keep tool-specific files thin.** Adapter files such as `CLAUDE.md` should import
   `AGENTS.md` (e.g., `@AGENTS.md` for Claude Code; see [`RULES.md`](RULES.md)) and hold
   only genuinely tool-specific notes—never duplicate or override rules from `AGENTS.md`.
3. **Resolve precedence in this order:**
   1. Explicit instructions in the user's current request
   2. Host `AGENTS.md` (project rules, commands, and overrides)
   3. Tool-specific adapter file (e.g., `CLAUDE.md`, only for non-conflicting tool hints)
   4. Portable always-on rules in `agents/RULES.md`
   5. Portable skills under `agents/skills/` (on-demand workflows and templates)

---

## Proportional rigor (work sizing)

Match process overhead to the actual risk and scope of the request. Daily work should
stay fast and clean; complex work should keep strong verification and traceability.

| Tier | Typical work | Planning & tracking | Verification | Documentation records |
| --- | --- | --- | --- | --- |
| **0 — Read-only** | Questions, explanations, routine code review, exploration | None | Read code/diffs; run read-only checks if helpful | **None** (stay read-only in chat unless the user asks to save a record) |
| **1 — Lightweight** | Typos, docs/comment tweaks, `.gitignore`/trivial config edits, small self-contained bug fixes, minor polish | Mental or 2–3 lines in chat | Targeted tests or fast sanity checks | **None** (commit message + concise chat summary are enough) |
| **2 — Standard** | New features, non-trivial bug fixes, cross-module refactors, API/schema/UI/build changes | Brief chat alignment (`docs/plans/` only if pre-edit design review must persist); sync any linked `docs/tasks/` item | Affected suites + regression tests + static/lint checks | **Record without duplication:** single-session PR → PR record only; non-PR work → one work log (link it if later turned into a PR); multi-session PR → one handoff anchor (`docs/tasks/`, draft PR finalized in place, or one work log linked from the PR) |
| **3 — Complex** | Multi-PR initiatives, architectural changes, breaking format/ABI changes, risky migrations, milestone/release audits | Living task tracker (`docs/tasks/`) for multi-PR initiatives + ADR (`docs/adr/`) + design plan (`docs/plans/`) as needed | Full test, integration, static, and packaging gates | Task tracker (for multi-PR initiatives) + ADR/plan + formal review (`docs/code-reviews/`) when auditing + non-duplicative PR record / work log / release notes |

> **Default rule when uncertain:** start at the lighter tier and escalate only when real
> ambiguity, architectural risk, or multi-session scope emerges.

---

## Skills catalogue

Load a skill only when the request enters its domain.

| Skill | File | Use when | Skip when |
| --- | --- | --- | --- |
| **project-dev** | [skills/project-dev/SKILL.md](skills/project-dev/SKILL.md) | Implementing features, bug fixes, or refactors at any tier | Pure read-only Q&A or review |
| **project-debug** | [skills/project-debug/SKILL.md](skills/project-debug/SKILL.md) | Diagnosing non-obvious bugs, race conditions, cross-platform/CI failures, packaging defects, or soundness issues | Obvious typos or trivial fixes whose root cause is clear from the diff |
| **project-testing** | [skills/project-testing/SKILL.md](skills/project-testing/SKILL.md) | Designing tests, selecting verification commands, or reporting check results | No behavior or verification claim is involved |
| **project-review** | [skills/project-review/SKILL.md](skills/project-review/SKILL.md) | Reviewing code, diffs, PRs, or milestone release readiness | Straightforward implementation with no review requested |
| **project-task** | [skills/project-task/SKILL.md](skills/project-task/SKILL.md) | Creating a tracker for multi-PR phased initiatives, or updating an existing active `docs/tasks/` entry when any change advances or completes it | Standalone single-PR changes (even multi-session or high-risk) and daily fixes (Tier 1) not linked to an existing `docs/tasks/` tracker |
| **project-records** | [skills/project-records/SKILL.md](skills/project-records/SKILL.md) | Writing durable records (PR records, work logs, plans, ADRs, formal reviews, investigations, benchmarks) | Tier 0 read-only requests and Tier 1 lightweight edits |
| **project-release** | [skills/project-release/SKILL.md](skills/project-release/SKILL.md) | Preparing versioned releases, release notes (`docs/releases/`), or preview builds | Regular feature or bug-fix work |
| **project-handoff** | [skills/project-handoff/SKILL.md](skills/project-handoff/SKILL.md) | Pausing unfinished work, switching agents/sessions, or resuming in a workspace with prior state | Ordinary single-session tasks that finish cleanly with no handoff |
| **project-adopt** | [skills/project-adopt/SKILL.md](skills/project-adopt/SKILL.md) | Onboarding a new host repo onto `agents/`, pulling `agent-skills` updates, or auditing/deduplicating `AGENTS.md` and `CLAUDE.md` | Ordinary feature, bug-fix, or review work |

---

## How the skills fit together

```text
Fast daily path (Tier 0–1):
  Request ──▶ project-review (chat only, read-only)
           └▶ project-dev ──▶ project-testing ──▶ concise reply / commit

Substantive & complex path (Tier 2–3):
  project-task (Tier 3 multi-PR tracker: docs/tasks/)
       │
       ▼
  project-dev (or project-debug) ──▶ optional plan / ADR / investigation (project-records)
       │
       ▼
  project-testing (targeted → full gates, honest reporting)
       │
       ▼
  project-review (chat review by default; docs/code-reviews/ for formal audits)
       │
       ▼
  project-records (non-duplicative PR record and/or consolidated work log)
       │
       ▼
  project-release (when shipping a versioned release: docs/releases/)
```

---

## Adopting `agents/` in another repository

### Option 1: Vendor into the host via `git subtree` (recommended)

Start at the host root with a clean working tree and an unused `agents/` path
(if `agents/` already exists, inspect and remove it in a prior commit before
importing).

```sh
# First import
git subtree add --prefix=agents https://github.com/Sqhh99/agent-skills.git main --squash

# Later updates, from a clean working tree
git subtree pull --prefix=agents https://github.com/Sqhh99/agent-skills.git main --squash
```

`--prefix` sets the destination. The repository root maps directly to
`agents/README.md`, `agents/RULES.md`, `agents/skills/`, `agents/templates/`, and
`agents/scripts/` without an extra directory named after the repository. Use `.agents/`
only if the host requires it, and update all host references—including the hook snippet
below—to match.

After importing or pulling updates, run the checklist in
[`skills/project-adopt/SKILL.md`](skills/project-adopt/SKILL.md) to align the host's
`AGENTS.md`, thin out any duplicated `CLAUDE.md`, and sync `.github/pull_request_template.md`.

### Option 2: Shared local clone (without vendoring)

If you prefer to share a single checkout across multiple repositories without
committing `agents/` into each host, clone outside your project worktrees and
reference its absolute path from your agent's global settings:

```sh
git clone --branch main https://github.com/Sqhh99/agent-skills.git "$HOME/.local/share/agent-skills"
```

### Configure the host

1. Add or update the host's root `AGENTS.md` with:
   - Project structure, module/layer boundaries, and coding conventions
   - Build, test (full and single-test), lint/format, and packaging commands
   - Any repository-specific workflow thresholds, record rules, PR checklist additions,
     PR screenshot hosting policy, version manifest paths, and enabled release channels
   - A short pointer table to `agents/README.md`, `agents/RULES.md`, and
     `agents/skills/*/SKILL.md`
2. If your team uses an agent that reads a separate entry file (such as `CLAUDE.md`),
   keep it as a thin import/pointer to `AGENTS.md` (for Claude Code, put `@AGENTS.md` in
   `CLAUDE.md`) instead of copying rules into both files.

### Templates & helper scripts

- **Starter templates (`templates/`):**
  - [`templates/AGENTS.md.template`](templates/AGENTS.md.template) — host root `AGENTS.md` skeleton
  - [`templates/CLAUDE.md.template`](templates/CLAUDE.md.template) — minimal `@AGENTS.md` wrapper for Claude Code
  - [`templates/pull_request_template.md`](templates/pull_request_template.md) — PR template aligned with `project-records` (including optional `## Screenshots`)
- **Helper scripts (`scripts/`):**
  - [`scripts/publish-pr-screenshots.sh`](scripts/publish-pr-screenshots.sh) — publishes lightweight static PR screenshots to a single-commit orphan branch (`pr-assets`) from an isolated temporary directory without touching the working tree, and prints ready-to-paste `<img>` Markdown using public/private-compatible `blob/...?raw=true` URLs
  - [`scripts/validate_repo.py`](scripts/validate_repo.py) — zero-dependency validator for skill frontmatter, `README.md` catalogue sync, `RULES.md` line budget, relative links, whitespace, and script syntax (also run in `.github/workflows/validate.yml`)

### Minimal `AGENTS.md` hook snippet

```markdown
## Agent workflow and skills

`AGENTS.md` is the single source of truth for repository rules. Follow the always-on rules
in [`agents/RULES.md`](agents/RULES.md) and the proportional rigor model in
[`agents/README.md`](agents/README.md), and load skills from `agents/skills/` as needed:

- Development: `agents/skills/project-dev/SKILL.md`
- Debugging & root-cause analysis: `agents/skills/project-debug/SKILL.md`
- Testing & verification: `agents/skills/project-testing/SKILL.md`
- Code review: `agents/skills/project-review/SKILL.md`
- Multi-phase tasks: `agents/skills/project-task/SKILL.md`
- Engineering records: `agents/skills/project-records/SKILL.md`
- Releases: `agents/skills/project-release/SKILL.md`
- Handoff & resume: `agents/skills/project-handoff/SKILL.md`
- Onboarding & skill sync: `agents/skills/project-adopt/SKILL.md`

### Project overrides
- Version manifests: `<e.g. package.json / Cargo.toml / CMakeLists.txt>`
- Release channels: `<e.g. stable only | stable + preview>`
- PR screenshot hosting: `<e.g. orphan branch (pr-assets) | upload script | PR UI drag-and-drop | docs/pull-requests/assets/>`
- Additional record rules: `<none, or specific repo exemptions/requirements>`
```

### Minimal `CLAUDE.md` wrapper (when using Claude Code)

```markdown
@AGENTS.md
```

---

## Maintaining this repository (anti-bloat rules)

- **Keep `RULES.md` concise.** Always-on rules should stay compact (target ≤ 100 lines;
  enforced ≤ 120 lines by `scripts/validate_repo.py`). Move multi-step workflows and
  templates into `skills/` or `templates/`.
- **Avoid cross-file duplication.** Keep detailed rules in their owning file (verification
  reporting in `project-testing`, record formats and screenshot rules in `project-records`,
  root-cause methodology in `project-debug`) and link instead of restating.
- **Run self-validation before committing:**
  ```sh
  python3 scripts/validate_repo.py
  ```
