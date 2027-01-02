#!/usr/bin/env bash
set -uo pipefail

mode="${1:-}"
if [[ -z "$mode" ]]; then
  echo "Usage: bash scripts/run_godot_check.sh --import|--main|tests/example_test.gd" >&2
  exit 2
fi

log_file="$(mktemp)"
status=0
require_test_marker=0

case "$mode" in
  --import)
    godot --headless --editor --path . --quit >"$log_file" 2>&1 || status=$?
    ;;
  --main)
    godot --headless --path . --quit-after 3 >"$log_file" 2>&1 || status=$?
    ;;
  tests/*.gd)
    require_test_marker=1
    timeout --signal=TERM --kill-after=5s 60s godot --headless --path . --quit-after 1200 --script "$mode" >"$log_file" 2>&1 || status=$?
    ;;
  *)
    echo "Unsupported Godot check mode or test path: $mode" >&2
    rm -f "$log_file"
    exit 2
    ;;
esac

cat "$log_file"

# The headless dummy renderer emits this exact null-mesh pair for valid
# mesh-backed nodes. It is not a project script/load error; the scene mesh
# audit separately checks every visible MeshInstance3D and particle draw pass.
# Filter only that exact engine diagnostic pair. All other ERROR logs remain fatal.
filtered_log="$(mktemp)"
awk '
  /ERROR: Parameter "m" is null\\.$/ {
    if (getline following > 0) {
      if (following ~ /at: mesh_get_surface_count \\(servers\\/rendering\\/dummy\\/storage\\/mesh_storage\\.h:120\\)$/) {
        next
      }
      print
      print following
      next
    }
  }
  { print }
' "$log_file" >"$filtered_log"

# Godot can emit parser/assertion errors while still returning exit code zero.
# Treat every non-allowlisted error as a failure.
if grep -Eq '(^|[[:space:]])ERROR:|SCRIPT ERROR:|Assertion failed:' "$filtered_log"; then
  echo "Godot check failed: script, load, or assertion error detected." >&2
  status=1
fi
rm -f "$filtered_log"

if [[ "$require_test_marker" -eq 1 ]] && ! grep -Eq '[A-Z0-9_]+_TESTS_PASSED' "$log_file"; then
  echo "Godot regression test failed: completion marker missing." >&2
  status=1
fi

rm -f "$log_file"
exit "$status"
