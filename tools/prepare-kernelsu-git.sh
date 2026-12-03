#!/usr/bin/env bash
# BakaSU's kernel/Kbuild derives the version code from the git history of the
# driver directory and refuses to build without a checkout.  We vendor the
# driver, so create a throwaway one-commit repo for it.
set -euo pipefail
TOP=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
K=$TOP/KernelSU

if [ -d "$K/.git" ]; then
  echo "KernelSU git metadata already present"
else
  git -C "$K" init -q
  git -C "$K" config user.name  "Kinesis"
  git -C "$K" config user.email "kinesis@localhost"
  git -C "$K" config commit.gpgsign false
  git -C "$K" add -A
  git -C "$K" commit -q -m "BakaSU (vendored kernel driver)"
  # Kbuild uses `git describe` for the version name; give it something to say
  git -C "$K" tag v4.2.0-rc3
fi

echo "KernelSU HEAD  : $(git -C "$K" rev-parse --short=8 HEAD)"
echo "commit count   : $(git -C "$K" rev-list --count HEAD)"
echo "KSU_VERSION    : $((30000 + $(git -C "$K" rev-list --count HEAD) + 700))"
