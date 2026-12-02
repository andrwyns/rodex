#!/usr/bin/env bash
# Build the pinned Luau toolchain from source with cargo and cmake.
# Use this where Rokit/GitHub release downloads are unavailable.
# Versions must match roblox/rokit.toml and scripts/linux-toolchain.txt.
#
#   scripts/install_luau_tools.sh [install-dir]   # default: ~/.local/bin
set -euo pipefail

ROJO=7.7.0
STYLUA=2.5.2
SELENE=0.31.0
LUNE=0.10.5
LUAU=0.736

PREFIX="${1:-$HOME/.local/bin}"
mkdir -p "$PREFIX"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

cargo install --locked --root "$WORK/cargo" "stylua@$STYLUA" --features luau
cargo install --locked --root "$WORK/cargo" "selene@$SELENE"
cargo install --locked --root "$WORK/cargo" "lune@$LUNE"
cargo install --locked --root "$WORK/cargo" "rojo@$ROJO"
cp "$WORK"/cargo/bin/* "$PREFIX/"

git clone --quiet --depth 1 --branch "$LUAU" https://github.com/luau-lang/luau.git "$WORK/luau"
cmake -S "$WORK/luau" -B "$WORK/luau/build" -DCMAKE_BUILD_TYPE=Release -DLUAU_BUILD_TESTS=OFF >/dev/null
cmake --build "$WORK/luau/build" --target Luau.Analyze.CLI --parallel >/dev/null
cp "$WORK/luau/build/luau-analyze" "$PREFIX/"

echo "Installed rojo $ROJO, stylua $STYLUA, selene $SELENE, lune $LUNE, luau-analyze $LUAU into $PREFIX"
