#!/bin/sh
# Lists the deviation entries of a run, one line per RUN/deviations/D<n>.md in
# numeric order: ID | Status | Raised by | title. The entry files are
# the only record; this index is derived from their header lines. A run with no
# entries prints nothing.
set -eu

[ $# -eq 1 ] || { echo "usage: deviations.sh RUN" >&2; exit 2; }
dir=$1/deviations
[ -d "$dir" ] || exit 0

for f in "$dir"/D*.md; do
	[ -e "$f" ] || continue
	n=${f##*/D}
	printf '%s\t%s\n' "${n%.md}" "$f"
done | sort -n | while IFS='	' read -r _ f; do
	awk '
		NR == 1 { sub(/^# /, ""); id = $0; sub(/:.*/, "", id); title = $0; sub(/^[^:]*: /, "", title); next }
		/^Status: / && status == "" { status = substr($0, 9) }
		/^Raised by: / && raised == "" { raised = substr($0, 12) }
		END { printf "%s | %s | %s | %s\n", id, status, raised, title }' "$f"
done
