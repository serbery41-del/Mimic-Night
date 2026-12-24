#!/bin/sh
# Fetch Valve's Steamworks redistributable libraries for the GodotSteam add-on.
#
# Why not commit them? The Steamworks SDK Access Agreement lets a licensee
# "reproduce and distribute the part of the SDK provided inside the folder
# named redistributable_bin ... along with the Licensee Software" - i.e. ship
# them inside a built game. Committing the bare Valve binaries to a public
# source repo is a grey area, so this repo does NOT commit them. Instead this
# script (used by CI, and usable locally) downloads the pinned GodotSteam
# release below, verifies its SHA-256, and copies only the two Valve libraries
# into the add-on folders, where the Godot exporter picks them up.
#
# Pinned: GodotSteam v4.24, Steamworks SDK 1.65, templates for Godot 4.5.x.
# The committed libgodotsteam.* binaries are GodotSteam 4.24 (MIT, see
# game/addons/godotsteam/license.md).
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
URL="https://github.com/GodotSteam/GodotSteam/releases/download/v4.24/godotsteam-g452-s165-gs424-templates.tar.xz"
SHA256="6df9c57ff5c7245c2ee6fab8058e2314d877bd2daa3e5e4387b122764ca6f855"
CACHE="${STEAM_LIBS_CACHE:-$ROOT/.cache/steamlibs}"
WIN_DIR="$ROOT/game/addons/godotsteam/win64"
LINUX_DIR="$ROOT/game/addons/godotsteam/linux64"

mkdir -p "$CACHE" "$WIN_DIR" "$LINUX_DIR"
TARBALL="$CACHE/godotsteam-g452-s165-gs424-templates.tar.xz"

if [ ! -f "$TARBALL" ]; then
  echo "Downloading GodotSteam v4.24 templates (for the Steam libraries)..."
  curl -L --fail -o "$TARBALL.tmp" "$URL"
  mv "$TARBALL.tmp" "$TARBALL"
fi

echo "Verifying SHA-256..."
printf '%s  %s\n' "$SHA256" "$TARBALL" | sha256sum -c -

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# Find the two libraries anywhere inside the archive (paths vary by release),
# extract just those files, and copy them into the add-on.
LISTING="$WORK/listing.txt"
tar -tJf "$TARBALL" > "$LISTING"

for spec in "steam_api64.dll:$WIN_DIR/steam_api64.dll" "libsteam_api.so:$LINUX_DIR/libsteam_api.so"; do
  name=${spec%%:*}
  dest=${spec#*:}
  entry=$(grep -E "/${name}$" "$LISTING" | head -n 1 || true)
  if [ -z "$entry" ]; then
    echo "ERROR: $name not found inside $TARBALL" >&2
    exit 1
  fi
  tar -xJf "$TARBALL" -C "$WORK" "$entry"
  cp "$WORK/$entry" "$dest"
  echo "Installed $name -> $dest"
done

ls -lh "$WIN_DIR/steam_api64.dll" "$LINUX_DIR/libsteam_api.so"
echo "Steam libraries ready. (They are git-ignored; never commit them.)"
