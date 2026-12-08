#!/bin/sh
# Commits the whole working tree with the message under `## Commit message` in
# RUN/steps/STEP/implementation.md, followed by TRAILER when given. For a
# plan step (a number, optionally with one letter, such as 4a) it then sets
# the step's Status line in plan.md to done.
# Prints the short hash. A unit whose latest review-<r>.md does not read
# `Verdict: pass`, a message body over five non-blank lines, or a hook that
# rejects the commit, fails the script with the reason.
# A fix round (a STEP that is not a number) with nothing to commit prints `none`;
# a numbered step with nothing to commit fails.
set -eu

[ $# -ge 2 ] && [ $# -le 3 ] || { echo "usage: commit-step.sh RUN STEP [TRAILER]" >&2; exit 2; }
run=$1
step=$2
is_plan_step() { printf '%s\n' "$step" | grep -Eq '^[0-9]+[a-z]?$'; }
report=$run/steps/$step/implementation.md
msg=$run/steps/$step/commit-msg.txt

review=$(ls "$run/steps/$step" 2>/dev/null | sed -n 's/^review-\([0-9][0-9]*\)\.md$/\1/p' | sort -n | tail -1)
[ -n "$review" ] || { echo "commit-step: $step has no review" >&2; exit 1; }
grep -qx 'Verdict: pass' "$run/steps/$step/review-$review.md" ||
	{ echo "commit-step: review-$review.md of $step does not say Verdict: pass" >&2; exit 1; }

awk '/^## Commit message/ { on = 1; next } on && /^## / { exit } on && !/^```/' "$report" > "$msg"
grep -q '[^[:space:]]' "$msg" || { echo "commit-step: no commit message in $report" >&2; exit 1; }
body=$(sed 1d "$msg" | grep -c '[^[:space:]]' || true)
[ "$body" -le 5 ] || { echo "commit-step: commit message body is $body lines in $report; the limit is 5" >&2; exit 1; }
[ $# -eq 3 ] && printf '\n%s\n' "$3" >> "$msg"

git add -A
if git diff --cached --quiet; then
	if is_plan_step; then
		echo "commit-step: step $step changed no file" >&2; exit 1
	fi
	echo none; exit 0
fi
git commit -q -F "$msg"
hash=$(git rev-parse --short HEAD)

if is_plan_step; then
	awk -v n="$step" -v h="$hash" '
		/^### Step [0-9]+[a-z]?:/ { on = ($3 == n ":") }
		on && /^- Status:/ { $0 = "- Status: done (" h ")"; on = 0 }
		{ print }' "$run/plan.md" > "$run/plan.md.tmp"
	mv "$run/plan.md.tmp" "$run/plan.md"
fi
echo "$hash"
