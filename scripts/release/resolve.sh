#!/usr/bin/env bash
set -euo pipefail

sha=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --sha) sha="$2"; shift 2 ;;
    *) break ;;
  esac
done

version="${1:?usage: resolve.sh [--sha SHA] VERSION}"
version="${version#v}"

if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$ ]]; then
  echo "::error::Invalid semantic version: ${version}" >&2
  exit 1
fi

tag="v${version}"
is_prerelease="false"
make_latest="true"
if [[ "$version" == *-* ]]; then
  is_prerelease="true"
  make_latest="false"
fi

if [ -n "$sha" ]; then
  existing="$(git ls-remote --tags --refs origin "refs/tags/${tag}" | cut -f 1 || true)"
  if [ -n "$existing" ] && [ "$existing" != "$sha" ]; then
    echo "::error::Tag ${tag} already exists at ${existing}, not ${sha}" >&2
    exit 1
  fi
fi

notes_start_tag=""
prev_tags="$(git tag --list 'v[0-9]*' --sort=-v:refname | grep -v '-' | grep -vx "${tag}" || true)"
if [ -n "$prev_tags" ]; then
  notes_start_tag="$(printf '%s\n' "$prev_tags" | head -n 1)"
fi

if [ -n "${GITHUB_OUTPUT:-}" ]; then
  {
    echo "version=${version}"
    echo "tag=${tag}"
    echo "name=bloodstream ${tag}"
    echo "is_prerelease=${is_prerelease}"
    echo "make_latest=${make_latest}"
    echo "notes_start_tag=${notes_start_tag}"
  } >> "$GITHUB_OUTPUT"
else
  echo "version=${version} tag=${tag} prerelease=${is_prerelease} latest=${make_latest} notes_start_tag=${notes_start_tag}"
fi
