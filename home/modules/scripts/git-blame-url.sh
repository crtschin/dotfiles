#!/usr/bin/env bash
# Usage: git-blame-url <file> <line>
# Opens, on GitHub, the line as it was in the commit that last changed it.
blame=$(git blame --porcelain -L "$2,+1" -- "$1")
read -r commit origin_line _ <<<"$blame"
origin_file=$(sed -n 's/^filename //p' <<<"$blame")
# gh browse prefixes a relative path with the cwd's offset from the repo root,
# and blame's path is already root-relative.
cd "$(git rev-parse --show-toplevel)" || exit
gh browse "$origin_file:$origin_line" --commit="$commit"
