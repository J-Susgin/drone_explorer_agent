#!/usr/bin/env bash
#
# ship.sh - the only way Claude adds, commits, pushes and opens a PR.
# See CLAUDE.md, "Git and file rules".
#
# Usage:
#   .claude/tools/ship.sh -m "docs: message" [-t "PR title"] [-B body.md] [-b base] [--allow-delete] -- <file> [<file> ...]
#
# Steps:
#   1. Refuse to run on main, master or a detached HEAD.
#   2. git add only the listed files. A listed file that no longer exists would
#      stage a deletion: refused unless --allow-delete (needs the user's yes).
#   3. git commit with the message.
#   4. git push the current branch to origin. Never forced.
#   5. Open a PR into the base branch (default main), or update the open one.
#
# Needs: git, gh (logged in), jq.

set -euo pipefail

MSG="" TITLE="" BODY_FILE="" BASE="main" ALLOW_DELETE=false
FILES=()

usage() {
    sed -n '5,7p' "$0" | sed 's/^# \{0,1\}//'
    exit 1
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -m) MSG="$2"; shift 2 ;;
        -t) TITLE="$2"; shift 2 ;;
        -B) BODY_FILE="$2"; shift 2 ;;
        -b) BASE="$2"; shift 2 ;;
        --allow-delete) ALLOW_DELETE=true; shift ;;
        --) shift; FILES=("$@"); break ;;
        *) usage ;;
    esac
done

[[ -n "$MSG" && ${#FILES[@]} -gt 0 ]] || usage

cd "$(git rev-parse --show-toplevel)"

# --- 1. branch check ---
BRANCH="$(git branch --show-current)"
case "$BRANCH" in
    ""|main|master) echo "[ship] Refused: on '${BRANCH:-detached HEAD}'. Work on a feature branch." >&2; exit 1 ;;
esac

# --- 2. add the listed files only ---
for f in "${FILES[@]}"; do
    if [[ ! -e "$f" ]] && ! $ALLOW_DELETE; then
        echo "[ship] Refused: '$f' does not exist, so adding it would delete it." >&2
        echo "[ship] Ask the user first, then rerun with --allow-delete." >&2
        exit 1
    fi
done
git add -- "${FILES[@]}"

if git diff --cached --quiet; then
    echo "[ship] Nothing to commit." >&2
    exit 1
fi
echo "[ship] Staged:"
git diff --cached --stat

# --- 3. commit ---
git commit -q -m "$MSG"
echo "[ship] Committed $(git rev-parse --short HEAD) on $BRANCH"

# --- 4. push (never forced) ---
git push -u origin "$BRANCH"

# --- 5. open or update the PR ---
REPO="$(git remote get-url origin | sed -E 's#(\.git)?$##; s#^.*github\.com[:/]##')"
OWNER="${REPO%%/*}"
EXISTING="$(gh api "repos/$REPO/pulls?head=$OWNER:$BRANCH&state=open" --jq '.[0].html_url // empty')"

if [[ -n "$EXISTING" ]]; then
    echo "[ship] PR updated: $EXISTING"
    exit 0
fi

ARGS=(-f "title=${TITLE:-$MSG}" -f "head=$BRANCH" -f "base=$BASE")
if [[ -n "$BODY_FILE" ]]; then
    ARGS+=(-F "body=@$BODY_FILE")
fi
URL="$(gh api "repos/$REPO/pulls" "${ARGS[@]}" --jq '.html_url')"
echo "[ship] PR opened: $URL"
