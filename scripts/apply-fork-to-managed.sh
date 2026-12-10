#!/usr/bin/env bash
# Apply the sleek-ui status rule onto the MANAGED runtime
# (~/.hermes/hermes-agent) after `hermes update`, then build the TUI.
#
#   1. hermes update          # managed checkout -> upstream; the update stashes the patch
#   2. bash <this script>     # applies the sleek-ui patch that fits, builds ui-tui
#
# The patch is picked by fit, not by name. Each `patches/sleek-ui-v*.patch` is a
# port to one upstream release, so exactly one applies to a given managed HEAD.
# When none applies, upstream moved: the script stops before any change and the
# newest patch must be ported first. It never applies a patch partly and never
# builds a tree it could not patch.
#
# A tree that already is exactly HEAD plus one sleek-ui patch is not patched
# again, only built, so a run after a failed build is the retry.
#
# The directsdk plugin patch is not handled here: it lives in the plugin
# directories under ~/.hermes, which `hermes update` does not touch (README).
#
# Options:
#   --check     dry run: say which patch fits, change nothing.
#   --help

set -euo pipefail

FORK="$(cd "$(dirname "$0")/.." && pwd)"
MANAGED="${HERMES_MANAGED:-$HOME/.hermes/hermes-agent}"
TOOLS="${HERMES_TOOLS:-$HOME/.hermes/tools}"
MODE="${1:-apply}"

case "$MODE" in
  apply|--check) ;;
  --help|-h) sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
  *) echo "unknown option: $MODE (use --check or --help)" >&2; exit 2 ;;
esac

if [[ ! -d "$MANAGED/.git" ]]; then
  echo "managed runtime not found at $MANAGED (set HERMES_MANAGED to override)" >&2
  exit 1
fi

shopt -s nullglob
PATCHES=("$FORK"/patches/sleek-ui-v*.patch)
shopt -u nullglob
if [[ ${#PATCHES[@]} -eq 0 ]]; then
  echo "no patches/sleek-ui-v*.patch in $FORK" >&2
  exit 1
fi

cd "$MANAGED"
MANAGED_HEAD="$(git rev-parse --short HEAD)"

# ---- already applied -----------------------------------------------------------
# True when the work tree is exactly HEAD plus patch $1: every tracked file
# matches and no other untracked file exists. A scratch index holds HEAD plus the
# patch, so nothing in the tree or the real index is touched. When the tree is
# the patch plus more, EXTRA lists the paths that are more.
EXTRA=""
tree_is_exactly() {
  local dir rc=1 extra
  dir="$(mktemp -d "${TMPDIR:-/tmp}/sleek-ui-index.XXXXXX")"
  if GIT_INDEX_FILE="$dir/index" git read-tree HEAD 2>/dev/null \
    && GIT_INDEX_FILE="$dir/index" git apply --cached --whitespace=nowarn "$1" 2>/dev/null; then
    extra="$(GIT_INDEX_FILE="$dir/index" git diff --name-only 2>/dev/null
      GIT_INDEX_FILE="$dir/index" git ls-files --others --exclude-standard)"
    if [[ -z "$extra" ]]; then rc=0; else EXTRA="$extra"; fi
  fi
  rm -rf "$dir"
  return "$rc"
}

ACTIVE=""
if [[ -n "$(git status --porcelain)" ]]; then
  for P in "${PATCHES[@]}"; do
    if tree_is_exactly "$P"; then
      ACTIVE="$P"
      break
    fi
  done
  if [[ -z "$ACTIVE" ]]; then
    echo "managed tree has changes that are not exactly one sleek-ui patch — stash or discard them first:" >&2
    if [[ -n "$EXTRA" ]]; then echo "$EXTRA"; else git status --porcelain; fi | head -5 >&2
    echo "Nothing changed." >&2
    exit 1
  fi
  echo "managed HEAD $MANAGED_HEAD already carries $(basename "$ACTIVE") — nothing to apply"
  [[ "$MODE" == "--check" ]] && exit 0
fi

# ---- pick the patch that fits and apply it -------------------------------------
if [[ -z "$ACTIVE" ]]; then
  FITS=()
  for P in "${PATCHES[@]}"; do
    if git apply --check --whitespace=nowarn "$P" 2>/dev/null; then
      FITS+=("$P")
    fi
  done
  if [[ ${#FITS[@]} -eq 0 ]]; then
    echo "ERROR: no sleek-ui patch applies to managed HEAD $MANAGED_HEAD (upstream drift)." >&2
    echo "Tried: $(printf '%s ' "${PATCHES[@]##*/}")" >&2
    echo "Nothing changed. Port the newest patch to this revision, save it as a new sleek-ui-v*.patch, then run again." >&2
    exit 1
  fi
  if [[ ${#FITS[@]} -gt 1 ]]; then
    echo "ERROR: more than one sleek-ui patch applies to managed HEAD $MANAGED_HEAD: $(printf '%s ' "${FITS[@]##*/}")" >&2
    echo "Nothing changed. Keep one patch per upstream release." >&2
    exit 1
  fi
  ACTIVE="${FITS[0]}"

  if [[ "$MODE" == "--check" ]]; then
    echo "would apply: $(basename "$ACTIVE") on managed HEAD $MANAGED_HEAD"
    exit 0
  fi

  git apply --whitespace=nowarn "$ACTIVE"
  echo "applied: $(basename "$ACTIVE") on managed HEAD $MANAGED_HEAD"
fi

# ---- build the TUI -------------------------------------------------------------
# Hermes rebuilds the TUI on launch when the source changed; building here makes
# a broken patch fail now instead of at the next `hermes`.
for D in "$TOOLS"/node-*/bin "$TOOLS"/pnpm-*; do
  [[ -d "$D" ]] && PATH="$D:$PATH"
done
export PATH
if ! command -v pnpm >/dev/null; then
  echo "ERROR: pnpm not found under $TOOLS or on PATH; the patch is applied but the TUI is not built." >&2
  echo "Put pnpm on PATH or point HERMES_TOOLS at the Hermes tools dir, then run this script again: it builds without patching again." >&2
  exit 1
fi
BUILD_LOG="$(mktemp "${TMPDIR:-/tmp}/sleek-ui-build.XXXXXX")"
if ! (cd "$MANAGED/ui-tui" && pnpm run build) >"$BUILD_LOG" 2>&1; then
  tail -20 "$BUILD_LOG" >&2
  echo "ERROR: TUI build failed with $(basename "$ACTIVE") applied (full log: $BUILD_LOG). Fix the cause, then run this script again." >&2
  exit 1
fi
rm -f "$BUILD_LOG"
if [[ ! -s "$MANAGED/ui-tui/dist/entry.js" ]]; then
  echo "ERROR: TUI build left no ui-tui/dist/entry.js" >&2
  exit 1
fi

echo "Done. TUI built with $(basename "$ACTIVE"). The next \`hermes update\` stashes it: run this script again after it."
