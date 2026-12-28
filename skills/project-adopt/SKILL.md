---
name: project-adopt
description: Onboard a host repository onto `agent-skills` or audit and upgrade an existing host after pulling `agents/` updates — syncing `git subtree`, aligning `AGENTS.md`, deduplicating `CLAUDE.md` into `@AGENTS.md`, and updating PR templates without losing project-specific rules.
---

# Project Adopt & Sync

This skill standardizes how a host repository adopts `agent-skills` for the first time or
upgrades cleanly after `agents/` is updated.

## When to use vs. when to skip

- **Use `project-adopt`** when adding `agents/` to a repository, pulling updates from
  `agent-skills` (`git subtree pull`), auditing drift between `AGENTS.md` and `CLAUDE.md`,
  or aligning a repository's PR template with `agents/templates/`.
- **Skip `project-adopt`** during ordinary feature, bug-fix, or review work.

---

## 1. Sync `agents/` into the host

Start from a clean working tree (preserve any unrelated user edits first—do not discard
or fold them in).

- **First-time adoption (vendored subtree):**
  ```sh
  git subtree add --prefix=agents https://github.com/Sqhh99/agent-skills.git main --squash
  ```
- **Upgrade existing subtree:**
  ```sh
  git subtree pull --prefix=agents https://github.com/Sqhh99/agent-skills.git main --squash
  ```
- **Shared local clone:** run `git pull --ff-only` in the shared clone instead of
  vendoring.

---

## 2. Audit and align `AGENTS.md`

Compare the host's root `AGENTS.md` against [`agents/templates/AGENTS.md.template`](../../templates/AGENTS.md.template)
and [`agents/README.md`](../../README.md):

1. **Preserve all real project facts.** Never delete repository-specific architecture,
   build/test commands, invariants, gotchas, or explicit project overrides.
2. **Ensure `agents/RULES.md` and current skills are registered.** Verify `AGENTS.md`
   points to `agents/RULES.md`, `agents/README.md`, and the current skills under
   `agents/skills/` (adding newly introduced skills such as `project-debug` or
   `project-handoff` when missing).
3. **Retire stale pre-tier boilerplate.** If `AGENTS.md` still requires a work log for
   *every* file change or formal archive for *every* review—and the repository no longer
   wants that override—migrate it to the proportional rigor model in `agents/README.md`
   (ask the user first if unsure whether a stricter rule is still intentional).
4. **Confirm project overrides are explicit.** Check `Record language`, `Version
   manifests`, `Release channels`, and `PR screenshot hosting` (e.g., `pr-assets` orphan
   branch, upload script, PR UI drag-and-drop, or opt-in repo directory).

---

## 3. Deduplicate `CLAUDE.md` (and other tool adapters)

Follow [`agents/RULES.md`](../../RULES.md) §1:

1. Read both `AGENTS.md` and `CLAUDE.md` completely before editing.
2. Move any **unique, still-valid project facts** (architecture notes, environment
   quirks, test commands, gotchas) found only in `CLAUDE.md` into `AGENTS.md` so nothing
   valuable is lost.
3. Reduce `CLAUDE.md` to a thin `@AGENTS.md` wrapper (using
   [`agents/templates/CLAUDE.md.template`](../../templates/CLAUDE.md.template)), keeping
   only genuinely Claude-specific hints, if any.
4. Repeat for any other tool-specific entry file that duplicates repository rules.

---

## 4. Align PR template and repository hygiene

1. **PR template:** Compare `.github/pull_request_template.md` (if present) with
   [`agents/templates/pull_request_template.md`](../../templates/pull_request_template.md).
   Add missing high-value sections (such as optional `## Screenshots` and screenshot
   sanitization) while preserving repo-specific checklist items and language.
2. **`.gitignore` sanity check:** Verify common OS/local junk (such as `.DS_Store`,
   `CMakeUserPresets.json`, build outputs, local datasets) is ignored where applicable.
3. **Verify before finishing:** Run `git diff --check`, confirm relative links in
   `AGENTS.md` and `CLAUDE.md` resolve, and summarize every rule migrated or retired so
   the user can review before committing or pushing.
