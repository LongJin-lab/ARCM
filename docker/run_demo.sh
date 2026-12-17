#!/bin/bash
# Runs the ARCM Octave demo; outputs go to $ARCM_OUT (default: a new temp dir).
# The upstream odefun.m prints t on every call; those lines are filtered out.
set -eo pipefail
ARCM_ROOT="${ARCM_ROOT:-/opt/ARCM}"
if [ -z "${ARCM_OUT:-}" ]; then ARCM_OUT="$(mktemp -d)"; fi
export ARCM_ROOT ARCM_OUT
mkdir -p "$ARCM_OUT"
cd "$ARCM_OUT"
octave-cli --no-gui --norc "$ARCM_ROOT/docker/run_demo.m" 2>&1 \
  | grep --line-buffered -v -E '^ *-?[0-9]+(\.[0-9]+)?(e[-+]?[0-9]+)? *$'
