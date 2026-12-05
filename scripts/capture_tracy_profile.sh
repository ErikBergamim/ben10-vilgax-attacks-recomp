#!/usr/bin/env bash
set -euo pipefail
umask 077

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CAPTURE="$ROOT/.tools/bin/tracy-capture"
CSVEXPORT="$ROOT/.tools/bin/tracy-csvexport"

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 <capture.tracy> [duration-seconds]" >&2
  exit 2
fi

TRACE_FILE="$1"
DURATION="${2:-60}"
CSV_FILE="$TRACE_FILE.csv"

if [[ ! "$DURATION" =~ ^[1-9][0-9]*$ ]]; then
  echo "Error: duration must be a positive integer number of seconds." >&2
  exit 2
fi
if [[ -e "$TRACE_FILE" || -e "$CSV_FILE" ]]; then
  echo "Error: the trace or output CSV already exists; choose another path." >&2
  exit 1
fi
if [[ ! -x "$CAPTURE" || ! -x "$CSVEXPORT" ]]; then
  echo "Error: Tracy tools are missing. Run scripts/build_tracy_tools.sh." >&2
  exit 1
fi

"$CAPTURE" \
  -a "${BEN10_TRACY_ADDRESS:-127.0.0.1}" \
  -o "$TRACE_FILE" \
  -s "$DURATION" \
  -m 10
"$CSVEXPORT" -e --truncated_mean=90 "$TRACE_FILE" > "$CSV_FILE"

echo "Trace saved to: $TRACE_FILE"
echo "Per-zone self-time statistics: $CSV_FILE"
