#!/bin/bash
# Run a headless test script; stop at once if it fails to compile, instead of idling to the timeout.
cd "$(dirname "$0")/.."
out=$(mktemp); timeout ${T:-60} godot --headless --path . -s "$@" >"$out" 2>&1 & p=$!
while kill -0 $p 2>/dev/null; do
  if grep -q "Failed to load script\|Failed to compile\|Invalid call. Nonexistent function 'new'" "$out"; then sleep 0.3; kill $p; break; fi; sleep 0.3; done
wait $p; rc=$?; cat "$out"; rm "$out"; exit $rc
