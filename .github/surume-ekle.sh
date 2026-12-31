#!/usr/bin/env bash
# Derlenen dosyaları GitHub sürümüne ekler: surume-ekle.sh ETİKET KLASÖR
# Sürüm yoksa taslak açar, açıklaması boşsa docs/surum-notu.md'yi yazar.
set -euo pipefail
tag=$1
dist=$2
notes=docs/surum-notu.md

if ! body=$(gh release view "$tag" --json body --jq .body 2>/dev/null); then
  prerelease=()
  [[ $tag == *-* ]] && prerelease=(--prerelease)
  gh release create "$tag" "$dist"/* --draft --title "NetTara ${tag#v}" \
    --notes-file "$notes" "${prerelease[@]}"
  exit 0
fi

gh release upload "$tag" "$dist"/* --clobber
if [[ -z ${body//[[:space:]]/} ]]; then
  gh release edit "$tag" --notes-file "$notes"
fi
