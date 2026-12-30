#!/usr/bin/env bash
# Kuiper: what the `verify` job of its CI (.github/workflows/ci.yml) runs,
# `make -f verify.mk all`: verify, extract to CUDA (with F*'s Custard
# backend and Kuiper's extraction plugin), and check for admits. If nvcc
# works (its ./configure checks), `all` also compiles the extracted CUDA;
# if a GPU is visible too, its tests (`make test`) run on it, as its CI's
# test-and-bench job does.
#
# Its makefiles use FSTAR_EXE as it is, rather than installing the nightly
# that fstar-commit pins in inst/.

# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/../lib.sh"
olympus_env
cd "$(src_dir kuiper)"

# Its marker for a binary package, which would skip building the extraction
# plugin. Earlier OlympusMons builds made it.
rm -f .packaged
args=(FSTAR_EXE="$FSTAR_EXE" Z3_VERSION="$OLYMPUS_Z3_VERSION")
pmake -f verify.mk all "${args[@]}"
if [ "$(sed -n 's/^export KUIPER_HAVE_NVCC=//p' .configure.output)" = 1 ]; then
  if nvidia-smi -L > /dev/null 2>&1; then
    pmake -f verify.mk test "${args[@]}"
  else
    msg "kuiper: no GPU, so its CUDA was compiled but not tested"
  fi
else
  msg "kuiper: no working nvcc, so its CUDA was extracted but not compiled"
fi
