#!/usr/bin/env bash
# Overnight runner: the producer in a fresh session per cycle, so no session runs out of context.
#
# Each cycle starts `claude -p --agent producer` with a clean context. The producer resumes from
# BOARD.md, features.json and the latest handoff/NN-producer.md, moves one unit of work (one
# feature, or one step of the final Gate C stage), writes a checkpoint, commits and exits.
# State lives in files and git, not in any session.
#
# Usage (from the project folder, with Studio open and `rojo serve` running):
#   tools/overnight.sh
#
# Stop it:  touch STOP   (finishes the current cycle, then stops)  or Ctrl-C (stops now).
#
# Settings (environment variables):
#   MAX_CYCLES=40       most cycles in one run
#   MAX_IDLE=3          stop after this many cycles in a row with no new commit
#   LIMIT_WAIT=1800     seconds to wait when a usage limit is hit, then retry
#   MAX_LIMIT_WAITS=12  most usage-limit waits in one run
#   BUDGET_USD=         optional spend cap per cycle (API billing only)
#   DRY_RUN=1           check everything and print the command, run nothing

set -uo pipefail
cd "$(dirname "$0")/.." || exit 1

MAX_CYCLES=${MAX_CYCLES:-40}
MAX_IDLE=${MAX_IDLE:-3}
LIMIT_WAIT=${LIMIT_WAIT:-1800}
MAX_LIMIT_WAITS=${MAX_LIMIT_WAITS:-12}
BUDGET_USD=${BUDGET_USD:-}
DRY_RUN=${DRY_RUN:-}

RUN_DIR="logs/overnight/$(date +%Y-%m-%d-%H%M)"
SUMMARY="$RUN_DIR/summary.tsv"

say() { printf '%s  %s\n' "$(date +%H:%M)" "$*" | tee -a "$RUN_DIR/run.log"; }
notify() { osascript -e "display notification \"$1\" with title \"Raid Night overnight\"" >/dev/null 2>&1 || true; }

mkdir -p "$RUN_DIR"

# --- Preconditions --------------------------------------------------------------------------
if pgrep -f "claude --agent producer" >/dev/null 2>&1; then
	say "A producer session is already open. Quit it first (its work is resumed from the files)."
	exit 1
fi
if ! pgrep -f "rojo serve" >/dev/null 2>&1; then
	say "rojo serve is not running. Start it in this folder and connect Studio's Rojo plugin."
	exit 1
fi
if ! pgrep -x RobloxStudio >/dev/null 2>&1; then
	say "Roblox Studio is not open. Open the test place first."
	exit 1
fi
if [ "$(git rev-parse --abbrev-ref HEAD)" != "main" ]; then
	say "The checkout is not on main. Rojo serves whatever is checked out; switch back to main."
	exit 1
fi
rm -f .overnight-done STOP

PROMPT='Overnight cycle. The owner is asleep and you are in a fresh session, so nothing from earlier sessions is in your context: the files are the state.

1. Read CLAUDE.md, BOARD.md, features.json and the newest handoff/NN-producer.md (if none, the newest handoff). If git shows uncommitted changes, they are from an interrupted cycle: find out which feature they belong to from the handoff and git diff --stat, run the four checks in CLAUDE.md, and carry on from there.
2. Do exactly one unit of work: take the current or next feature through the build-feature skill until its passes is true or it is blocked. When every feature passes or is blocked, the unit is the next step of the final stage instead (re-run scenarios in batches, the full review, then the Gate C report).
3. Then write a new handoff/NN-producer.md checkpoint (state, decisions taken, exact next step), update BOARD.md, commit everything on main, and end with a summary of at most five lines.
4. Only when the Gate C report is written and committed, also create the empty file .overnight-done.

Follow "Overnight mode" in your instructions to keep your context small.'

CMD=(claude -p "$PROMPT" --agent producer --permission-mode auto --output-format json)
if [ -n "$BUDGET_USD" ]; then CMD+=(--max-budget-usd "$BUDGET_USD"); fi

if [ -n "$DRY_RUN" ]; then
	say "Dry run. Preconditions passed. Each cycle would run:"
	printf '  %q' "${CMD[@]:0:1}" "-p" "<cycle prompt>" "${CMD[@]:3}"
	echo
	rm -rf "$RUN_DIR"
	exit 0
fi

# Keep the Mac and its display awake while this script runs (Studio screenshots fail on a locked screen).
caffeinate -dimsu -w $$ &

printf 'cycle\tstarted\tminutes\tturns\tcost_usd\tnew_commits\tresult\n' >"$SUMMARY"
say "Started. Logs: $RUN_DIR. Stop with: touch STOP"

idle=0
limit_waits=0
cycle=0
while [ "$cycle" -lt "$MAX_CYCLES" ]; do
	if [ -f STOP ]; then say "STOP file found."; rm -f STOP; break; fi
	if [ -f .overnight-done ]; then say "Gate C report is done."; break; fi

	cycle=$((cycle + 1))
	before=$(git rev-parse HEAD)
	started=$(date +%H:%M)
	t0=$(date +%s)
	say "Cycle $cycle started."

	"${CMD[@]}" >"$RUN_DIR/cycle-$cycle.json" 2>"$RUN_DIR/cycle-$cycle.err"
	rc=$?

	minutes=$((($(date +%s) - t0) / 60))
	out="$RUN_DIR/cycle-$cycle.json"
	is_error=$(jq -r '.is_error // "unknown"' "$out" 2>/dev/null || echo unknown)
	result=$(jq -r '.result // ""' "$out" 2>/dev/null | tr '\n\t' '  ' | cut -c1-300)
	turns=$(jq -r '.num_turns // ""' "$out" 2>/dev/null)
	cost=$(jq -r '.total_cost_usd // ""' "$out" 2>/dev/null)
	after=$(git rev-parse HEAD)
	commits=$(git rev-list --count "$before..$after")
	printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$cycle" "$started" "$minutes" "$turns" "$cost" "$commits" "$result" >>"$SUMMARY"

	# A usage limit or overload: wait and retry the same work. It doesn't count as idle.
	if [ "$rc" -ne 0 ] || [ "$is_error" = "true" ]; then
		if grep -qiE "usage limit|rate limit|limit reached|overloaded|429|529" "$out" "$RUN_DIR/cycle-$cycle.err" 2>/dev/null; then
			limit_waits=$((limit_waits + 1))
			if [ "$limit_waits" -gt "$MAX_LIMIT_WAITS" ]; then say "Usage limit hit too many times. Stopping."; break; fi
			say "Usage limit or overload (exit $rc). Waiting $((LIMIT_WAIT / 60)) minutes, then retrying."
			sleep "$LIMIT_WAIT"
			continue
		fi
		say "Cycle $cycle ended with an error (exit $rc). See $RUN_DIR/cycle-$cycle.err"
	fi

	if [ "$commits" -eq 0 ]; then
		idle=$((idle + 1))
		say "Cycle $cycle: no new commit ($idle in a row). $result"
		if [ "$idle" -ge "$MAX_IDLE" ]; then say "No progress for $MAX_IDLE cycles. Stopping."; break; fi
	else
		idle=0
		say "Cycle $cycle: $commits new commit(s), ${minutes} min. $result"
	fi
done

say "Finished after $cycle cycle(s). Summary: $SUMMARY"
notify "Finished after $cycle cycles. See BOARD.md."
