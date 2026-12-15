#!/usr/bin/env bash
# Re-test the Milestone realm locally.
# Why the copy: `gno test` run on a standalone directory fetches gno.land/p/...
# imports from the chain RPC (https://rpc.gno.land), which is unreachable from
# this VM (TLS handshake fails). Inside the gno source tree's examples/
# workspace the same imports resolve from the local clone, so tests run offline.
# This script syncs the canonical files into that workspace overlay, rewrites
# the module path to match the overlay location, and runs the suite.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OVERLAY="$ROOT/gno/examples/gno.land/r/demo/milestone"
mkdir -p "$OVERLAY"
cp "$ROOT/milestone/milestone.gno" "$ROOT/milestone/milestone_test.gno" "$OVERLAY/"
printf 'module = "gno.land/r/demo/milestone"\ngno = "0.9"\n' > "$OVERLAY/gnomod.toml"
sed -i 's#gno.land/r/milestone#gno.land/r/demo/milestone#g' "$OVERLAY/milestone_test.gno"
cd "$OVERLAY"
"$ROOT/bin/gno" test -v ./...
