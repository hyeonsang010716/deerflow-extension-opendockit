#!/usr/bin/env bash
# Release check of this extension (release_check = true in deerflow-compatibility.toml).
#
# The DevOps runner starts this in the host's backend directory after it has
# installed the candidate wheel in the host environment (DEERFLOW_PYTHON).
# Installing the extension moves a package that the host locks, so this builds
# the locked host once more without the extension, records what differs, and
# runs the same host tests in both.
set -euo pipefail

# Pilot only: fail on every host but the pinned one, to see a failure that is
# advisory only.
if [[ "$DEERFLOW_HOST_SHA" != 67acf28bdc15a2e252708817b397e192eccd587a ]]; then
  echo "Pilot: failing on purpose on a host that is not the pinned one." >&2
  exit 1
fi

HOST_TESTS=(
  tests/test_file_conversion.py
  tests/test_file_conversion_cancellation.py
  tests/test_converters.py
  tests/test_uploads_router.py
  tests/test_upload_companions.py
  tests/test_uploads_manager.py
  tests/test_client_upload_snapshot.py
  tests/test_read_file_tool_binary.py
  tests/test_local_sandbox_encoding.py
  tests/test_readability.py
)

locked="$(mktemp -d)/locked"
UV_PROJECT_ENVIRONMENT="$locked" uv sync --locked --group dev

"$DEERFLOW_PYTHON" "$DEERFLOW_EXTENSION_SOURCE/host_compat/compare_environments.py" \
  "$locked/bin/python" "$DEERFLOW_PYTHON" | tee -a "${GITHUB_STEP_SUMMARY:-/dev/null}"

for python in "$locked/bin/python" "$DEERFLOW_PYTHON"; do
  PYTHONPATH=. "$python" -m pytest -q "${HOST_TESTS[@]}"
  "$python" -m pytest -q "$DEERFLOW_EXTENSION_SOURCE/host_compat"
done
