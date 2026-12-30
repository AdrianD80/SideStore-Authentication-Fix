#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest=${1:-reconstructed}
mkdir "$dest"
get_source() {
  mkdir -p "$3"
  curl --retry 2 -fsSL "https://codeload.github.com/SideStore/$1/tar.gz/$2" | tar -xz -C "$3" --strip-components=1
}
get_source SideStore "$(cat review/SideStore-Base-Commit.txt)" "$dest"
get_source SideSign "$(cat review/SideSign-Base-Commit.txt)" "$dest/Dependencies/SideSign"
get_source minimuxer f7799c48a95a09ec4c94a8df58b0a55e0d8bb2bb "$dest/Dependencies/minimuxer"
(cd "$dest" && patch -s -p1 <  "$OLDPWD/review/SideStore-Changes.patch")
(cd "$dest/Dependencies/SideSign" && patch -s -p1 <  "$OLDPWD/review/SideSign-Changes.patch")
rm "$dest/.gitmodules"
if [[ "$dest" != src ]]; then python3 review/compare.py src "$dest"; fi
