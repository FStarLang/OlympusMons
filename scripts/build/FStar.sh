#!/usr/bin/env bash
# Build F* (with Pulse and KaRaMeL) through stage 3 and install it as a
# binary package in _work/fstar, which all downstream projects use. Also
# snapshot the parts of the F* source tree that some projects need, so
# that they do not depend on the F* tree, where F*'s own CI may be running.
# An existing package built from the current commit is reused, unless
# CLEAN=1.

# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/../lib.sh"
# The Z3 of this F* commit, for F* and every project built against it.
"$OLYMPUS_ROOT/scripts/install-z3.sh"
# The .NET SDK, for F*'s tests and the projects.
"$OLYMPUS_ROOT/scripts/install-dotnet.sh"
base_env
cd "$(src_dir FStar)"

rev=$(git rev-parse HEAD)
# Like an official nightly package, if this is the commit of a nightly:
# fstar.exe --version names the nightly (some projects check it, e.g.
# pal-csharp's palcs).
nightly=''
if [ "$rev" = "$(hash_of FStar)" ] && [ -z "$(git status --porcelain --untracked-files=no)" ]; then
  nightly=$(recorded_fstar_nightly)
fi

# Also like an official package, it has the Z3 that F* uses by default
# where F* looks first (lib/fstar/z3-VER/bin/z3), so that --locate_z3 gives
# its full path rather than the name of the one in PATH.
package_z3 () {
  local ver
  ver=$(z3_version)
  mkdir -p "$FSTAR_PKG/lib/fstar/z3-$ver/bin"
  cp "$Z3_BIN/z3-$ver" "$FSTAR_PKG/lib/fstar/z3-$ver/bin/z3"
  "$FSTAR_PKG/bin/fstar.exe" --locate_z3 "$ver"
}

if [ "${CLEAN:-0}" != 1 ] \
   && [ -z "$(git status --porcelain --untracked-files=no)" ] \
   && [ "$(cat "$FSTAR_PKG/.olympus-rev" 2> /dev/null)" = "$rev $nightly" ]; then
  package_z3
  msg "FStar: $FSTAR_PKG is up to date"
  exit 0
fi

# The version is baked into the stage 3 executable, by a dune rule that does
# not depend on FSTAR_VERSION: have both remade, so that they cannot be
# those of an earlier build of this tree with another version.
rm -f stage3/dune/_build/default/fstar-guts/FStarC_Version.ml \
  stage3/dune/_build/default/fstarc-full/fstarc3_full.exe
FSTAR_VERSION=$nightly pmake 3
rm -f fstar.tar.gz
FSTAR_VERSION=$nightly pmake package FSTAR_TAG= FSTAR_PACKAGE_Z3=false

rm -rf "$FSTAR_PKG" "$FSTAR_SRC"
tmp=$(mktemp -d "$OLYMPUS_WORK/fstar.XXXXXX")
tar -C "$tmp" -xzf fstar.tar.gz
mv "$tmp/fstar" "$FSTAR_PKG"
rmdir "$tmp"

# The layout of a KaRaMeL source tree, which projects expect in KRML_HOME.
mkdir "$FSTAR_PKG/karamel"
ln -s ../bin/krml "$FSTAR_PKG/karamel/krml"
ln -s ../include/krml "$FSTAR_PKG/karamel/include"
ln -s ../lib/krml "$FSTAR_PKG/karamel/krmllib"

# Pulse's makefile library (mk/) and examples (e.g. DICE, used by EverParse).
mkdir -p "$FSTAR_SRC"
git ls-files -z pulse | tar --null -T - -cf - | tar -C "$FSTAR_SRC" -xf -

package_z3
version=$("$FSTAR_PKG/bin/fstar.exe" --version | head -n 1)
echo "$version"
if [ -n "$nightly" ] && [ "$version" != "F* $nightly" ]; then
  echo "FStar: built $FSTAR_PKG/bin/fstar.exe reports '$version', not 'F* $nightly'" >&2
  exit 1
fi
"$FSTAR_PKG/bin/fstar.exe" --version | tail -n +2
echo "$rev $nightly" > "$FSTAR_PKG/.olympus-rev"
