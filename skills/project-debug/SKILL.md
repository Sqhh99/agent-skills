---
name: project-debug
description: Diagnose non-obvious bugs, race conditions, cross-platform/CI failures, packaging defects, and soundness issues systematically — reproducing with evidence, disproving hypotheses, fixing root causes with red-then-green regression tests, and archiving investigations only when worth preserving. Project-, stack-, and agent-agnostic; reads repo commands from `AGENTS.md`.
---

# Project Debugging & Root-Cause Investigation

This skill provides a disciplined, evidence-driven debugging workflow for non-obvious
failures—preventing shotgun edits, symptom masking, and premature "fixed" claims.

## When to use vs. when to skip

- **Use `project-debug`** for non-obvious runtime bugs, flaky tests, race conditions,
  packaging/deployment failures, CI-only or OS-specific defects, protocol/parser
  corruption, or algorithm/solver soundness bugs.
- **Skip `project-debug`** for obvious typos, straightforward compile errors, or trivial
  single-line fixes whose cause is immediately clear from the diff.

## Project-specific configuration

Read [`AGENTS.md`](../../../AGENTS.md) for:
- Build, single-test, sanitizer/race-detector, and packaging commands
- Platform/toolchain differences (e.g., macOS vs. Windows MSVC/WSL vs. Linux CI)
- Diagnostic flags, fixture helpers, and local data isolation rules

---

## Core debugging workflow

### 1. Capture exact evidence & reproduce
- Record the exact symptom: error message, stack trace, exit code, input/seed, OS,
  toolchain, and commit SHA.
- Build the smallest deterministic reproducer possible (single test case, fixture, seed,
  or synthetic replay). Never run destructive reproducers against real user settings,
  saves, or live production data.
- If the failure only reproduces on another OS, CI runner, or unavailable hardware, state
  that boundary explicitly before theorizing.

### 2. Form ranked hypotheses before editing production code
- Read the actual execution path from entry point to failure site—do not guess from error
  text alone.
- List 2–3 concrete hypotheses ordered by likelihood, and state what observation would
  **prove or falsify** each one.
- Check recent commits (`git log`) or environmental deltas (compiler/Qt/SDK version,
  deployed plugins/DLLs, headless flags, locale, endianness/width) when behavior regressed.

### 3. Isolate & disprove systematically
- Change one variable at a time (targeted logging, minimal probe, `git bisect`, sanitizer
  or `-race` / repeated stress run).
- Rule out dead ends explicitly so you do not circle back to them.
- Remove all temporary debug instrumentation before finishing.

### 4. Fix the root cause (red → green)
- Write or isolate a regression test that **fails** before the fix (for the real reason,
  not a compile error) and **passes** after the fix whenever practical.
- Fix the underlying mechanism at the right architectural layer. Do not paper over a defect
  with broad `catch`/error swallowing, arbitrary `sleep` calls, retries without a cause,
  weakened assertions, or relaxed lint/layering/integrity checks.

### 5. Verify honestly on the real failure surface
- Re-run the reproducer and affected test suites on the final state of the files (see
  `project-testing`).
- Do **not** claim a cross-platform or CI-only bug is fixed solely from a local build or a
  different OS/toolchain; distinguish verified local checks from pending target-OS/CI
  verification clearly.

### 6. Archive when the trail is worth preserving
- For ordinary bugs whose root cause is obvious from the commit and regression test, a
  clear commit message (and PR record if Tier 2+) is enough.
- For subtle bugs, race conditions, platform quirks, or soundness failures whose ruled-out
  hypotheses or reproduction seeds will save future contributors hours, write an
  `Investigation` record under `docs/investigations/YYYY-MM-DD-<topic>.md` using
  [`project-records`](../project-records/SKILL.md).
