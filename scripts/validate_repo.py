#!/usr/bin/env python3
"""Validate agent-skills repository structure, frontmatter, links, and hygiene."""

from __future__ import annotations

import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SKILLS_DIR = ROOT / "skills"
README_PATH = ROOT / "README.md"
RULES_PATH = ROOT / "RULES.md"
MAX_RULES_LINES = 120

LINK_RE = re.compile(r"(?<!!)\[[^\]]+\]\(([^)]+)\)")
FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")


def strip_fenced_blocks(text: str) -> list[tuple[int, str]]:
    """Return (1-based line number, line) tuples outside fenced code blocks."""
    out: list[tuple[int, str]] = []
    fence_char = ""
    fence_len = 0
    for idx, line in enumerate(text.splitlines(), start=1):
        m = FENCE_RE.match(line)
        if m:
            marker = m.group(1)
            if not fence_char:
                fence_char = marker[0]
                fence_len = len(marker)
                continue
            if marker[0] == fence_char and len(marker) >= fence_len:
                fence_char = ""
                fence_len = 0
                continue
        if not fence_char:
            out.append((idx, line))
    return out


def parse_frontmatter(path: pathlib.Path) -> tuple[dict[str, str], list[str]]:
    errors: list[str] = []
    lines = path.read_text(encoding="utf-8").splitlines()
    if not lines or lines[0].strip() != "---":
        return {}, [f"{path.relative_to(ROOT)}: missing opening YAML frontmatter '---'"]
    end_idx = None
    for i in range(1, len(lines)):
        if lines[i].strip() == "---":
            end_idx = i
            break
    if end_idx is None:
        return {}, [f"{path.relative_to(ROOT)}: missing closing YAML frontmatter '---'"]
    meta: dict[str, str] = {}
    for line in lines[1:end_idx]:
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if ":" not in line:
            errors.append(f"{path.relative_to(ROOT)}: malformed frontmatter line: {line!r}")
            continue
        key, val = line.split(":", 1)
        meta[key.strip()] = val.strip().strip('"').strip("'")
    return meta, errors


def check_skills(errors: list[str]) -> list[str]:
    if not SKILLS_DIR.is_dir():
        errors.append("skills/ directory is missing")
        return []
    skill_names: list[str] = []
    for entry in sorted(SKILLS_DIR.iterdir()):
        if not entry.is_dir():
            continue
        skill_file = entry / "SKILL.md"
        if not skill_file.is_file():
            errors.append(f"skills/{entry.name}: missing SKILL.md")
            continue
        meta, fm_errors = parse_frontmatter(skill_file)
        errors.extend(fm_errors)
        name = meta.get("name", "")
        desc = meta.get("description", "")
        if not name:
            errors.append(f"skills/{entry.name}/SKILL.md: missing frontmatter 'name'")
        elif name != entry.name:
            errors.append(
                f"skills/{entry.name}/SKILL.md: frontmatter name {name!r} "
                f"does not match directory name {entry.name!r}"
            )
        if not desc:
            errors.append(f"skills/{entry.name}/SKILL.md: missing frontmatter 'description'")
        skill_names.append(entry.name)
    return skill_names


def check_readme_catalogue(skill_names: list[str], errors: list[str]) -> None:
    text = README_PATH.read_text(encoding="utf-8")
    documented = set(re.findall(r"skills/([a-z0-9-]+)/SKILL\.md", text))
    actual = set(skill_names)
    missing = sorted(actual - documented)
    extra = sorted(documented - actual)
    for name in missing:
        errors.append(f"README.md: skill '{name}' exists under skills/ but is not referenced")
    for name in extra:
        errors.append(f"README.md: references missing skill 'skills/{name}/SKILL.md'")


def check_rules_budget(errors: list[str]) -> None:
    if not RULES_PATH.is_file():
        errors.append("RULES.md is missing")
        return
    line_count = len(RULES_PATH.read_text(encoding="utf-8").splitlines())
    if line_count > MAX_RULES_LINES:
        errors.append(
            f"RULES.md has {line_count} lines (limit: {MAX_RULES_LINES}); "
            "keep always-on rules concise and move detailed workflows to skills/"
        )


def check_markdown_links(errors: list[str]) -> None:
    md_files = sorted(
        p
        for p in ROOT.rglob("*.md")
        if ".git" not in p.parts
    )
    for md in md_files:
        rel_md = md.relative_to(ROOT)
        for lineno, line in strip_fenced_blocks(md.read_text(encoding="utf-8")):
            for raw_target in LINK_RE.findall(line):
                target = raw_target.strip().split()[0]
                if target.startswith(("http://", "https://", "mailto:", "#")):
                    continue
                target_path = target.split("#", 1)[0]
                if not target_path:
                    continue
                # Intentional host-repo references outside this vendored subtree.
                if target_path in ("../../../AGENTS.md", "../../AGENTS.md"):
                    continue
                resolved = (md.parent / target_path).resolve()
                try:
                    resolved.relative_to(ROOT.resolve())
                except ValueError:
                    errors.append(
                        f"{rel_md}:{lineno}: link {target!r} resolves outside repository"
                    )
                    continue
                if not resolved.exists():
                    errors.append(f"{rel_md}:{lineno}: broken relative link {target!r}")


def check_whitespace_and_scripts(errors: list[str]) -> None:
    for path in sorted(ROOT.rglob("*")):
        if ".git" in path.parts or not path.is_file():
            continue
        if path.suffix in {".md", ".py", ".sh", ".yml", ".yaml", ".template"}:
            text = path.read_text(encoding="utf-8")
            if text and not text.endswith("\n"):
                errors.append(f"{path.relative_to(ROOT)}: missing trailing newline")
            for lineno, line in enumerate(text.splitlines(), start=1):
                if line.endswith((" ", "\t")):
                    errors.append(f"{path.relative_to(ROOT)}:{lineno}: trailing whitespace")
        if path.suffix == ".sh":
            proc = subprocess.run(
                ["bash", "-n", str(path)],
                capture_output=True,
                text=True,
                check=False,
            )
            if proc.returncode != 0:
                errors.append(
                    f"{path.relative_to(ROOT)}: bash syntax check failed: {proc.stderr.strip()}"
                )
        if path.suffix == ".py":
            proc = subprocess.run(
                [sys.executable, "-m", "py_compile", str(path)],
                capture_output=True,
                text=True,
                check=False,
            )
            if proc.returncode != 0:
                errors.append(
                    f"{path.relative_to(ROOT)}: python syntax check failed: {proc.stderr.strip()}"
                )


def main() -> int:
    errors: list[str] = []
    skill_names = check_skills(errors)
    check_readme_catalogue(skill_names, errors)
    check_rules_budget(errors)
    check_markdown_links(errors)
    check_whitespace_and_scripts(errors)

    if errors:
        print("Validation failed:", file=sys.stderr)
        for err in errors:
            print(f"  - {err}", file=sys.stderr)
        return 1

    print(
        f"Validation passed: {len(skill_names)} skills checked, "
        f"RULES.md within budget ({len(RULES_PATH.read_text(encoding='utf-8').splitlines())}/{MAX_RULES_LINES} lines), "
        "links and scripts clean."
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
