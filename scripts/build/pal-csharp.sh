#!/usr/bin/env bash
# pal-csharp: its CI (.github/workflows/ci.yml) runs `make build`, `make lib`
# and `make test` (the translator, its Pulse library, and its tests,
# examples and samples, with their lints).
#
# It runs F* as tools/fstar/bin/fstar.exe (through tools/run-fstar.sh, which
# adds its Pulse library to the include path), a path that many of its files
# name; `make tools` would install the nightly that tools/fstar-version.txt
# pins there. Instead, tools/fstar is the OlympusMons F* package, which has
# the same layout, and make is told not to remake it.

# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/../lib.sh"
olympus_env
# Its makefiles run F* through tools/run-fstar.sh unless FSTAR_EXE says
# otherwise.
unset FSTAR_EXE
cd "$(src_dir pal-csharp)"

rm -rf tools/fstar
ln -s "$FSTAR_PKG" tools/fstar
# Its .gitignore has tools/fstar/, which does not match a symlink.
exclude=$(git rev-parse --git-path info/exclude)
mkdir -p "$(dirname "$exclude")"
grep -qx /tools/fstar "$exclude" 2> /dev/null || echo /tools/fstar >> "$exclude"

# Its extracted tests are compiled with the opam switch's OCaml.
pmake -o tools/fstar/bin/fstar.exe build lib
pmake -o tools/fstar/bin/fstar.exe test
