#!/usr/bin/env bash
# Opens a pull request that points the formula at correxxt's newest release, if the formula does
# not have it yet. Run by .github/workflows/update.yml on a checkout of the default branch.
set -euo pipefail
cd "$(dirname "$0")/.."

# Published releases only. A tag that is not vX.Y.Z is ignored.
tags=$(gh api 'repos/antiguru/correxxt/releases?per_page=100' \
    --jq '.[] | select(.draft or .prerelease | not) | .tag_name')
newest=$(grep -Ex 'v[0-9]+\.[0-9]+\.[0-9]+' <<< "$tags" | sort -V | tail -n 1 || true)
if [ -z "$newest" ]; then
    echo "correxxt has no release yet"
    exit 0
fi

current=$(sed -nE 's|^  url ".*/download/(v[0-9]+\.[0-9]+\.[0-9]+)/.*|\1|p' Formula/correxxt.rb)
if [ -z "$current" ]; then
    echo "::error::Formula/correxxt.rb names no release"
    exit 1
fi
if [ "$(printf '%s\n' "$current" "$newest" | sort -V | tail -n 1)" = "$current" ]; then
    echo "The formula has $current, and the newest release is $newest"
    exit 0
fi

branch=update-$newest
if [ -n "$(gh pr list --head "$branch" --state all --json number --jq '.[].number')" ]; then
    echo "$newest already has a pull request"
    exit 0
fi

bash scripts/update-formula.sh "$newest"
git switch --create "$branch"
git -c user.name='github-actions[bot]' \
    -c user.email='41898282+github-actions[bot]@users.noreply.github.com' \
    commit --quiet --message "Update correxxt to ${newest#v}" -- Formula/correxxt.rb
# Replaces a branch that an earlier run left without a pull request.
git push --force origin "$branch"
gh pr create --base main --head "$branch" --title "Update correxxt to ${newest#v}" --body \
"The version and the two SHA-256 sums come from the [release $newest](https://github.com/antiguru/correxxt/releases/tag/$newest) of correxxt.

Press **Approve workflows to run** below to install and test it on macOS and Linux."
