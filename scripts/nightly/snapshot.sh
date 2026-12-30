#!/usr/bin/env bash
# Usage: scripts/nightly/snapshot.sh <project>
#
# <project> has just built, against the F* that the nightly advanced to,
# the commit that push-olympus.sh is about to push. If the project keeps a
# snapshot of its generated code in its tree (snapshot_commit in lib.sh:
# kuiper's dist/), update it from what that build generated, and commit
# it on top, locally. The commit is left in
# $OLYMPUS_WORK/nightly/fixed/<project>.hash, which push-olympus.sh pushes
# and the Publish job records, and the commit it is on top of in
# $OLYMPUS_WORK/nightly/snapshot/<project>.
#
# It only adds generated files to what was built, so it is not built again.
# Like the nightly bump, the next nightly's rebase drops it and makes its
# own.

# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/../lib.sh"

p=${1:?usage: snapshot.sh <project>}
src=$(src_dir "$p")
fixed=$OLYMPUS_WORK/nightly/fixed/$p.hash

summary () { [ -n "${GITHUB_STEP_SUMMARY:-}" ] && printf '%s\n' "$*" >> "$GITHUB_STEP_SUMMARY"; return 0; }

built=$(OLYMPUS_HASHES=$OLYMPUS_WORK/candidate-hashes.txt hash_of "$p")
[ -f "$fixed" ] && built=$(cat "$fixed")
head=$(git -C "$src" rev-parse HEAD)
if [ "$head" != "$built" ]; then
  echo "::error title=$p::the tree is at ${head:0:12}, not at ${built:0:12}, the commit that was built; not updating its snapshot" >&2
  exit 1
fi

olympus_env
if ! snapshot_commit "$p" "$src"; then
  git -C "$src" reset -q --hard "$built"
  echo "::warning title=$p::could not update the snapshot of its generated code" >&2
  exit 1
fi
new=$(git -C "$src" rev-parse HEAD)
if [ "$new" = "$built" ]; then
  msg "$p: the snapshot of its generated code is up to date"
  exit 0
fi

# Kept alive until push-olympus.sh pushes it.
git -C "$src" update-ref refs/olympus/snapshot "$new"
mkdir -p "$(dirname "$fixed")" "$OLYMPUS_WORK/nightly/snapshot"
echo "$new" > "$fixed"
echo "$built" > "$OLYMPUS_WORK/nightly/snapshot/$p"
git -C "$src" show --stat --format='%h %s' "$new" | tail -n 20
summary "\`$p\`: updated the snapshot of its generated code, \`${new:0:12}\` (on \`${built:0:12}\`):"
summary ""
summary '```'
summary "$(git -C "$src" diff --stat "$built" "$new" | tail -n 1)"
summary '```'
