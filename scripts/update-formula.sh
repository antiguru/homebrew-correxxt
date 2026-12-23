#!/usr/bin/env bash
# Points Formula/correxxt.rb at a published correxxt release:
#
#   update-formula.sh vX.Y.Z [SHA256SUMS]
#
# Takes the sums of the two archives the formula installs from the release's SHA256SUMS, or from
# the file given as the second argument. Changes nothing unless every value has the form it should.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
formula=$root/Formula/correxxt.rb
tag=${1:-}
sums=${2:-}

fail() {
    echo "update-formula.sh: $*" >&2
    exit 1
}

[[ $tag =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || fail "'$tag' is not a vX.Y.Z tag"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
if [ -z "$sums" ]; then
    sums=$work/SHA256SUMS
    curl --fail --silent --show-error --location --proto '=https' --output "$sums" \
        "https://github.com/antiguru/correxxt/releases/download/$tag/SHA256SUMS" ||
        fail "the release $tag has no SHA256SUMS to download"
fi

# The sum of the archive for target $1: its one line in SHA256SUMS.
sum_of() {
    local file=correxxt-$tag-$1.tar.gz sum
    sum=$(awk -v file="$file" '$2 == file || $2 == "*" file { print $1 }' "$sums")
    [[ $sum =~ ^[0-9a-f]{64}$ ]] || fail "SHA256SUMS has no single SHA-256 sum for $file"
    echo "$sum"
}
macos=$(sum_of aarch64-apple-darwin)
linux=$(sum_of x86_64-unknown-linux-gnu)

awk -v tag="$tag" -v macos="$macos" -v linux="$linux" '
    /^  # PLACEHOLDER/ { skipping = 1 }
    skipping && /^  #/ { next }
    { skipping = 0 }
    /^  url "/ { urls += gsub(/v[0-9]+\.[0-9]+\.[0-9]+/, tag) }
    /^    macos: "[0-9a-f]+",$/ { sub(/"[0-9a-f]+"/, "\"" macos "\""); sums++ }
    /^    linux: "[0-9a-f]+",$/ { sub(/"[0-9a-f]+"/, "\"" linux "\""); sums++ }
    { print }
    END { if (urls != 2 || sums != 2) exit 1 }
' "$formula" > "$work/correxxt.rb" || fail "$formula does not have the lines this script fills in"
cat "$work/correxxt.rb" > "$formula"
echo "$formula: $tag"
