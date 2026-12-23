#!/usr/bin/env bash
set -euo pipefail

version="${1:?usage: stamp-version.sh VERSION}"
version="${version#v}"

file="pkg/protocol/src/protocol.blood"
tmp="$(mktemp)"
sed -E "s/^pub const APP_VERSION: str = \".*\"/pub const APP_VERSION: str = \"${version}\"/" "$file" > "$tmp"
mv "$tmp" "$file"
grep -q "pub const APP_VERSION: str = \"${version}\"" "$file"
echo "stamped APP_VERSION=${version} in ${file}"
