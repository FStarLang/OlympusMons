#!/usr/bin/env bash
# Usage: scripts/install-dotnet.sh
#
# Install Microsoft's build of the .NET 10 SDK (the latest release) in
# _work/dotnet, with Microsoft's dotnet-install.sh. base_env puts it first in
# PATH, ahead of Ubuntu's dotnet-sdk-10.0: Ubuntu 26.04's build of the
# runtime intermittently aborts with "Internal CLR error. (0x80131506)",
# e.g. at the start of a `dotnet build`, where Microsoft's build of the same
# version does not (https://github.com/dotnet/runtime/issues/138219).
# An SDK that is already installed is kept.

# shellcheck source=scripts/lib.sh
source "$(dirname "$0")/lib.sh"

script=$(mktemp)
trap 'rm -f "$script"' EXIT
curl -fsSL --retry 3 --max-time 300 -o "$script" https://dot.net/v1/dotnet-install.sh
bash "$script" --channel 10.0 --install-dir "$DOTNET_DIR" --no-path
msg ".NET SDK $("$DOTNET_DIR/dotnet" --version) installed in $DOTNET_DIR"
