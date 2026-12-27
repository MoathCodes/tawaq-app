#!/usr/bin/env bash
# Generate the app's code.
#
# Root .gitignore ignores *.g.dart / *.freezed.dart, so a fresh clone cannot
# compile before this has run.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"

echo "==> initialize pinned submodules"
git submodule sync --recursive
git submodule update --init --recursive --depth 1

echo "==> codegen"
flutter pub get --enforce-lockfile
dart run build_runner build
