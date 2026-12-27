#!/usr/bin/env bash
# sync.sh — commit and push changed dotfiles.
# Run daily by dotfiles-sync.timer, or by hand: ~/dotfiles/sync.sh
set -euo pipefail

cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"

# One sync at a time.
exec 9>"${XDG_RUNTIME_DIR:-/tmp}/dotfiles-sync.lock"
flock -n 9 || exit 0

# Only files git already tracks (the symlinked configs). New untracked files are
# left alone — add those with `git add` yourself.
git add -u

if ! git diff --cached --quiet; then
  git commit -q -m "auto: sync config $(date +%F)"
  echo "committed: $(git log -1 --format='%h %s')"
fi

# Push if there is anything local the remote doesn't have yet. This also
# retries pushes that failed earlier (e.g. machine was offline).
if [ -n "$(git log --oneline @{u}..HEAD 2>/dev/null)" ]; then
  git push -q origin HEAD
  echo "pushed: $(git log -1 --format='%h')"
fi
