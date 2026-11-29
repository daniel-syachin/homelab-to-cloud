#!/usr/bin/env bash
# Blocks a commit if staged changes contain any string from a local denylist.
# The denylist lives outside the repo, so the private values never get committed.
# One fixed string per line, e.g. AWS account ID, real bucket name, public IP, email.
set -euo pipefail

list="${DENYLIST:-$HOME/.config/sre-portfolio/denylist}"

if [[ ! -s "$list" ]]; then
  echo "denylist: $list missing or empty, create it first" >&2
  exit 1
fi

if git diff --cached -U0 --no-color \
    | grep '^+' | grep -v '^+++' \
    | grep -n -F -i -f "$list" >/dev/null; then
  echo "denylist: staged changes contain a private string. Files:" >&2
  while read -r f; do
    git show ":$f" 2>/dev/null | grep -q -F -i -f "$list" && echo "  $f" >&2
  done < <(git diff --cached --name-only --diff-filter=AM)
  exit 1
fi
