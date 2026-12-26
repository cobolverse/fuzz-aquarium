#!/bin/sh
# tools/build-site.sh OUT [AQUARIUM.json]
#
# The page as Pages serves it: site/, the tank's data, and cobgl's compiler
# and stage at the commit in tools/cobgl.rev (cobgl has no build step, so its
# src/ is all the page needs). COBGL=path/to/a/cobgl/checkout skips the clone.
set -eu
out=$1
data=${2:-site/data/aquarium.json}
root=$(cd "$(dirname "$0")/.." && pwd)
rev=$(cat "$root/tools/cobgl.rev")
rm -rf "$out"
cp -r "$root/site" "$out"
mkdir -p "$out/data" "$out/cobgl"
[ "$(cd "$(dirname "$data")" && pwd)/$(basename "$data")" = "$(cd "$out/data" && pwd)/aquarium.json" ] || cp "$data" "$out/data/aquarium.json"
if [ -n "${COBGL:-}" ]; then
    src=$COBGL
else
    src=$(mktemp -d)
    git -C "$src" init -q
    git -C "$src" fetch -q --depth 1 https://github.com/cobolverse/cobgl "$rev"
    git -C "$src" checkout -q FETCH_HEAD
fi
cp "$src"/src/*.js "$out/cobgl/"
cp "$src"/LICENSE "$out/cobgl/" 2>/dev/null || true
echo "$rev" > "$out/cobgl/REVISION"
echo "site in $out (cobgl $(echo "$rev" | cut -c1-7))"
