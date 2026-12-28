#!/usr/bin/env bash
# Publish lightweight static PR screenshots to a single-commit orphan branch
# (default: pr-assets) without touching the caller's working tree or code branches.
#
# Usage:
#   publish-pr-screenshots.sh --pr <number|slug> [options] <image1> [image2 ...]
#
# Options:
#   --pr <id>        Required. PR number (e.g. 42 -> pr-42/) or kebab-case slug.
#   --branch <name>  Target orphan branch name (default: pr-assets).
#   --remote <name>  Git remote name (default: origin).
#   --max-kb <n>     Max allowed size per image in KiB (default: 500).
#   --width <px>     Default HTML <img> width in generated Markdown (default: 760).
#   --prune-closed   Prune pr-<n>/ folders whose PR is no longer open (requires gh).
#   --dry-run        Validate images and print Markdown output without pushing.
#   -h, --help       Show this help text.

set -euo pipefail

PR_ID=""
BRANCH="pr-assets"
REMOTE="origin"
MAX_KB=500
IMG_WIDTH=760
PRUNE_CLOSED=0
DRY_RUN=0
FILES=()

usage() {
  sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'
}

die() {
  echo "error: $*" >&2
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --pr)
      [[ $# -ge 2 ]] || die "--pr requires a value"
      PR_ID="$2"
      shift 2
      ;;
    --branch)
      [[ $# -ge 2 ]] || die "--branch requires a value"
      BRANCH="$2"
      shift 2
      ;;
    --remote)
      [[ $# -ge 2 ]] || die "--remote requires a value"
      REMOTE="$2"
      shift 2
      ;;
    --max-kb)
      [[ $# -ge 2 ]] || die "--max-kb requires a value"
      MAX_KB="$2"
      shift 2
      ;;
    --width)
      [[ $# -ge 2 ]] || die "--width requires a value"
      IMG_WIDTH="$2"
      shift 2
      ;;
    --prune-closed)
      PRUNE_CLOSED=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    --)
      shift
      while [[ $# -gt 0 ]]; do
        FILES+=("$1")
        shift
      done
      ;;
    -*)
      die "unknown option: $1"
      ;;
    *)
      FILES+=("$1")
      shift
      ;;
  esac
done

[[ -n "$PR_ID" ]] || die "--pr is required (pass a PR number or slug)"
[[ ${#FILES[@]} -gt 0 ]] || die "provide at least one static screenshot file (.png, .jpg, .jpeg, .webp)"
[[ "$MAX_KB" =~ ^[0-9]+$ ]] && [[ "$MAX_KB" -gt 0 ]] || die "--max-kb must be a positive integer"
[[ "$IMG_WIDTH" =~ ^[0-9]+$ ]] && [[ "$IMG_WIDTH" -gt 0 ]] || die "--width must be a positive integer"

if [[ "$PR_ID" =~ ^[0-9]+$ ]]; then
  PR_DIR="pr-${PR_ID}"
elif [[ "$PR_ID" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
  PR_DIR="$PR_ID"
else
  die "invalid --pr value '$PR_ID' (use digits or [A-Za-z0-9._-])"
fi

# Validate git context without modifying the caller's repo.
REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || die "run inside a git repository"
REMOTE_URL="$(git -C "$REPO_ROOT" remote get-url "$REMOTE" 2>/dev/null)" || die "remote '$REMOTE' not found"
SHORT_SHA="$(git -C "$REPO_ROOT" rev-parse --short HEAD 2>/dev/null || echo "uncommitted")"
GIT_USER_NAME="$(git -C "$REPO_ROOT" config user.name 2>/dev/null || echo "pr-assets-bot")"
GIT_USER_EMAIL="$(git -C "$REPO_ROOT" config user.email 2>/dev/null || echo "pr-assets@users.noreply.github.com")"

# Detect GitHub owner/repo from SSH or HTTPS remote URL.
GH_REPO=""
if [[ "$REMOTE_URL" =~ github\.com[:/]([^/]+/[^/.]+)(\.git)?$ ]]; then
  GH_REPO="${BASH_REMATCH[1]}"
fi

# Validate every input file: static images only, size within budget, unique basenames.
MAX_BYTES=$((MAX_KB * 1024))
SEEN_NAMES=""
ABS_FILES=()
for f in "${FILES[@]}"; do
  [[ -f "$f" ]] || die "file not found: $f"
  base="$(basename "$f")"
  ext="${base##*.}"
  ext_lower="$(printf '%s' "$ext" | tr '[:upper:]' '[:lower:]')"
  case "$ext_lower" in
    png|jpg|jpeg|webp)
      ;;
    mp4|mov|webm|mkv|avi|gif)
      die "refusing animated/video file '$f': only static screenshots (.png, .jpg, .jpeg, .webp) are allowed"
      ;;
    *)
      die "unsupported file type '$f': allowed extensions are .png, .jpg, .jpeg, .webp"
      ;;
  esac
  size_bytes="$(wc -c < "$f" | tr -d '[:space:]')"
  if [[ "$size_bytes" -eq 0 ]]; then
    die "file is empty: $f"
  fi
  if [[ "$size_bytes" -gt "$MAX_BYTES" ]]; then
    size_kb=$(((size_bytes + 1023) / 1024))
    die "file '$f' is ${size_kb} KiB (limit: ${MAX_KB} KiB); crop or compress it first (or pass --max-kb)"
  fi
  if [[ "$SEEN_NAMES" == *"|${base}|"* ]]; then
    die "duplicate filename '$base' in arguments"
  fi
  SEEN_NAMES="${SEEN_NAMES}|${base}|"
  dir_part="$(cd "$(dirname "$f")" && pwd)"
  ABS_FILES+=("${dir_part}/${base}")
done

print_markdown() {
  local base rel_path url alt
  for f in "${ABS_FILES[@]}"; do
    base="$(basename "$f")"
    rel_path="${PR_DIR}/${SHORT_SHA}/${base}"
    alt="${base%.*}"
    alt="${alt//[-_]/ }"
    if [[ -n "$GH_REPO" ]]; then
      url="https://github.com/${GH_REPO}/blob/${BRANCH}/${rel_path}?raw=true"
    else
      url="${BRANCH}:${rel_path}"
    fi
    printf '<img src="%s" width="%s" alt="%s">\n' "$url" "$IMG_WIDTH" "$alt"
  done
}

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "# Dry run passed (${#ABS_FILES[@]} screenshot(s) -> ${REMOTE}/${BRANCH}:${PR_DIR}/${SHORT_SHA}/)" >&2
  print_markdown
  exit 0
fi

# Optionally collect open PR numbers before mutating the temp clone.
OPEN_PRS=""
if [[ "$PRUNE_CLOSED" -eq 1 ]]; then
  if [[ -n "$GH_REPO" ]] && command -v gh >/dev/null 2>&1; then
    if raw_open="$(gh api "repos/${GH_REPO}/pulls?state=open&per_page=100" --jq '.[].number' 2>/dev/null)"; then
      OPEN_PRS="$(printf '\n%s\n' "$raw_open")"
    else
      echo "warning: could not query open PRs via gh; skipping --prune-closed" >&2
      PRUNE_CLOSED=0
    fi
  else
    echo "warning: --prune-closed requires a GitHub remote and gh CLI; skipping prune" >&2
    PRUNE_CLOSED=0
  fi
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/pr-assets.XXXXXX")"
cleanup() {
  rm -rf "$WORK_DIR"
}
trap cleanup EXIT

git -C "$WORK_DIR" init -q
git -C "$WORK_DIR" config user.name "$GIT_USER_NAME"
git -C "$WORK_DIR" config user.email "$GIT_USER_EMAIL"

PUSHED=0
for attempt in 1 2 3; do
  BASE_SHA=""
  # Reset temp working tree cleanly between retries.
  find "$WORK_DIR" -mindepth 1 -maxdepth 1 ! -name .git -exec rm -rf {} +

  if git -C "$WORK_DIR" fetch -q --depth=1 "$REMOTE_URL" "$BRANCH" 2>/dev/null; then
    BASE_SHA="$(git -C "$WORK_DIR" rev-parse FETCH_HEAD)"
    git -C "$WORK_DIR" checkout -q -f --detach FETCH_HEAD
  fi

  # Replace previous screenshots for this PR.
  rm -rf "${WORK_DIR:?}/${PR_DIR}"

  # Optionally prune pr-<n> directories for closed/merged PRs.
  if [[ "$PRUNE_CLOSED" -eq 1 ]]; then
    for entry in "$WORK_DIR"/pr-*; do
      [[ -d "$entry" ]] || continue
      ename="$(basename "$entry")"
      if [[ "$ename" =~ ^pr-([0-9]+)$ ]]; then
        num="${BASH_REMATCH[1]}"
        if [[ "$ename" != "$PR_DIR" ]] && [[ "$OPEN_PRS" != *$'\n'"${num}"$'\n'* ]]; then
          rm -rf "$entry"
        fi
      fi
    done
  fi

  TARGET_DIR="${WORK_DIR}/${PR_DIR}/${SHORT_SHA}"
  mkdir -p "$TARGET_DIR"
  for f in "${ABS_FILES[@]}"; do
    cp "$f" "${TARGET_DIR}/$(basename "$f")"
  done

  git -C "$WORK_DIR" checkout -q --orphan "tmp-${attempt}"
  git -C "$WORK_DIR" add -A
  git -C "$WORK_DIR" commit -q -m "chore(pr-assets): update screenshots for ${PR_DIR} (${SHORT_SHA})"

  if [[ -n "$BASE_SHA" ]]; then
    if git -C "$WORK_DIR" push -q "--force-with-lease=refs/heads/${BRANCH}:${BASE_SHA}" "$REMOTE_URL" "HEAD:refs/heads/${BRANCH}"; then
      PUSHED=1
      break
    fi
  else
    if git -C "$WORK_DIR" push -q "$REMOTE_URL" "HEAD:refs/heads/${BRANCH}"; then
      PUSHED=1
      break
    fi
  fi
  sleep "$attempt"
done

[[ "$PUSHED" -eq 1 ]] || die "failed to push '${BRANCH}' after 3 attempts (concurrent update or permission error)"

print_markdown
