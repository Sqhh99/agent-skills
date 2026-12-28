# Agent Rules

Always-on, cross-project rules that apply across tasks and coding agents.

- Keep this file concise and high-signal: rules here stay loaded across ordinary sessions.
- Put repository-specific rules, architecture, commands, and overrides in the host
  repository's root `AGENTS.md` (which takes precedence over this file).
- Put multi-step, domain-specific workflows and templates under `skills/`.

---

## 1. Repository Instruction Files

- **Keep `AGENTS.md` as the single canonical guide.** Put all project-specific rules,
  conventions, architecture notes, commands, and workflow overrides in the repository's
  root `AGENTS.md`. Do not split project guidance across multiple independent files.
- **Make `CLAUDE.md` reference `AGENTS.md` instead of duplicating it.** When a repository
  uses Claude Code alongside other agents, `CLAUDE.md` must import `AGENTS.md` using
  Claude Code's native `@` import syntax:
  ```markdown
  @AGENTS.md
  ```
  Add extra lines to `CLAUDE.md` only for genuinely Claude-specific hints that do not
  belong in `AGENTS.md`. Never duplicate or contradict rules from `AGENTS.md`.
- **Write updates to `AGENTS.md`, not `CLAUDE.md`.** Whenever asked to initialize
  repository instructions (e.g., `/init`), record a convention, or update agent guidance,
  edit `AGENTS.md` directly. Create `CLAUDE.md` with `@AGENTS.md` if needed; if an
  existing `CLAUDE.md` duplicates project rules, consolidate them into `AGENTS.md` and
  reduce `CLAUDE.md` back to `@AGENTS.md`.
- **Apply the same thin-adapter pattern to other tools.** Any other tool- or IDE-specific
  instruction file should reference or import `AGENTS.md` rather than duplicating rules.

## 2. Language & Documentation

- **Default to English for repository artifacts.** Use ASCII for code identifiers and
  write code comments, commit messages, PR descriptions, and repository docs/records in
  English—unless the host `AGENTS.md` or the user explicitly specifies another language.
- **Match the user's language in chat and keep quotes verbatim.** Reply to the user in
  their language; when quoting user requests in engineering records, preserve the
  original text verbatim without translating or paraphrasing.

## 3. Cross-Platform & Environment Hygiene

- **Verify the active OS and toolchain before building or testing.** Do not assume host
  OS, compiler, or shell layout (e.g., macOS vs. Windows MSVC/WSL vs. Linux VM).
- **Never hardcode or commit machine-specific paths.** Keep local toolchain prefixes,
  SDK/Qt paths, user home directories, and local overrides (such as `CMakeUserPresets.json`)
  in environment variables or git-ignored local config.
- **Never extrapolate verification across platforms or toolchains.** A build, cross-compile,
  or test pass on one OS/toolchain (e.g., macOS Qt 6) does not verify runtime behavior on
  another (e.g., Windows Qt 5 or CI); state what was actually verified vs. unverified.

## 4. Workspace, Reference Repos & Data Isolation

- **Keep reference repos and real user data untouched.** Never modify or commit inside
  local reference repositories, external third-party datasets, or live user settings,
  saves, AppData, or Recycle Bin. Use isolated temporary directories, fakes, and
  synthetic fixtures in tests and debugging.
- **Preserve unrelated local work and commit hygiene.** Never revert, overwrite, or fold
  unrelated dirty files into your changes. Never stage OS junk (`.DS_Store`), build
  outputs (`out/`, `build/`, `target/`), local datasets, secrets, or unapproved binary
  media (such as videos or temporary screenshots).

## 5. Git & Publishing Boundaries

- **Use Conventional Commits.** Format commit subjects as `type(scope): concise imperative
  summary` (e.g., `feat:`, `fix:`, `docs:`, `test:`, `refactor:`, `ci:`, `chore:`) unless
  the host `AGENTS.md` defines a different format.
- **Do not publish or rewrite shared Git state unprompted.** Never run `git push`,
  force-push, merge into the default branch, open/merge PRs, or create/push release tags
  (`v*`) without explicit user instruction.

## 6. Verification & Guardrail Integrity

- **Never weaken guardrails to make checks pass.** Do not relax layering checks, compiler
  or linter flags (e.g., `-D warnings`), test assertions, or integrity/hash checks to
  silence a failure—fix the underlying root cause.
- **Report verification honestly.** Only claim a check passed if it ran on the final
  state of the modified files. Leave unrun checkboxes unticked and state plainly what
  was skipped or not run and why.

## 7. Localization (i18n)

- **Keep localized UI text complete.** In repositories with localization configured,
  route every new or modified user-visible string through the project's translation
  mechanism and update all configured locales together—never leave hardcoded untranslated
  UI strings or missing translation keys.
