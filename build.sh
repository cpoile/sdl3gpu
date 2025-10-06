#!/bin/bash
set -euo pipefail

cd ~/git/odin/hello-sdl3
mkdir -p build

LIBS_DIR_NAME="'$HOME'/.local/lib"
EXTRA_LINKER_FLAGS="'-Wl,-rpath,${LIBS_DIR_NAME}'"

odin build src \
  -define:USE_TRACKING_ALLOCATOR=true \
  -collection:bindings=bindings \
  -extra-linker-flags:"${EXTRA_LINKER_FLAGS}" \
  -debug \
  -out:build/prog

# Bail out early if no argument was passed (avoids unbound variable error)
if [ $# -eq 0 ]; then
  exit 0
fi

if [ "$1" == "run" ]; then
  ./build/prog
fi
