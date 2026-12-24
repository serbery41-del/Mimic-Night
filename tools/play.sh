#!/bin/sh
# Mimic: Night Shift - Linux launcher.
# Runs the native Linux build with the OpenGL Compatibility renderer,
# through gamemoderun if it is installed. Extra game args pass through.
cd "$(dirname "$0")"
chmod +x MimicNightShift.x86_64
if command -v gamemoderun >/dev/null 2>&1; then
  exec gamemoderun ./MimicNightShift.x86_64 --rendering-driver opengl3 "$@"
fi
exec ./MimicNightShift.x86_64 --rendering-driver opengl3 "$@"
