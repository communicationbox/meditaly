#!/bin/bash
# Tutti i test che girano senza finestra, uno dopo l'altro, ognuno con il suo tempo massimo.
# Fallisce se un test esce con errore, supera il tempo o scrive «SCRIPT ERROR».
#   GODOT=/percorso/Godot tests/run_all.sh [--veloce] [cartella_log]
# --veloce salta i test lunghi (rete vera, partite tra IA).
G="${GODOT:-/Applications/Godot 2.app/Contents/MacOS/Godot}"
FAST=0
if [ "$1" = "--veloce" ]; then FAST=1; shift; fi
L="${1:-$(mktemp -d)}"
cd "$(dirname "$0")/.." || exit 1
mkdir -p "$L/net" "$L/lobby"
FAILED=()

# corre un comando con un tempo massimo (macOS non ha timeout)
limited() {
	local secs=$1; shift
	perl -e 'alarm shift; exec @ARGV' "$secs" "$@"
}

run() {
	local name=$1 secs=$2; shift 2
	local log="$L/$name.log"
	local t0=$SECONDS
	limited "$secs" "$@" > "$log" 2>&1
	local rc=$?
	local errs
	errs=$(grep -c 'SCRIPT ERROR\|Parse Error' "$log")
	if [ "$rc" = 0 ] && [ "$errs" = 0 ]; then
		printf "OK    %-14s %3ds\n" "$name" $((SECONDS - t0))
	else
		printf "NO    %-14s %3ds  (uscita %s, errori di script %s: %s)\n" "$name" $((SECONDS - t0)) "$rc" "$errs" "$log"
		FAILED+=("$name")
	fi
}

for t in rules controls campaign news_skip lobby net_resume updater castle_layout settings_panel; do
	run "$t" 400 "$G" --headless --path . -s "tests/$t.gd"
done
if [ "$FAST" = 0 ]; then
	run matchups 900 "$G" --headless --path . -s tests/matchups.gd
	run stuck 900 "$G" --headless --path . -s tests/stuck.gd -- --seed 1
	run net_test 300 tests/net_test.sh "$L/net"
	run lobby_net 240 tests/lobby_net.sh "$L/lobby"
fi

echo "registri in $L"
if [ ${#FAILED[@]} -gt 0 ]; then
	echo "falliti: ${FAILED[*]}"
	exit 1
fi
echo "tutti i test passati"
