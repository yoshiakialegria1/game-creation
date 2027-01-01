#!/bin/bash
# bash runall.sh                      every test, about four minutes, and only says what went wrong
# bash runall.sh "ten.luau door" ...  just these, with the last lines each one prints
cd "$(dirname "$0")"

if [ $# -gt 0 ]; then
	printf '%s\n' "$@" | xargs -P 4 -I{} bash -c 'o=$(timeout 170 tools/bin/lune run {} 2>&1 | tail -${LINES_OUT:-4} | cut -c1-520); echo "[{}] $o"'
	exit
fi

one() {
	local out code
	out=$(timeout 170 tools/bin/lune run $1 2>&1)
	code=$?
	if [ $code -ne 0 ] || grep -qE '\b(ERR|FAIL|FRAME)\b|(errors|wrong|unreachable) [1-9]' <<<"$out"; then
		printf '%s\n' "PROBLEM [$1] exit $code"$'\n'"$(tail -12 <<<"$out" | cut -c1-300)"
	else
		echo "ok [$1]"
	fi
}
export -f one

log=$(mktemp)
tools/bin/lune run studio/build.luau >/dev/null # the copy with the robot in it
one "play.luau walk" | tee "$log" # first: it leaves the save that the tests with "from" start with
printf '%s\n' \
	"studio/try.luau alone" "studio/try.luau three" \
	"play.luau full" "play.luau false" "play.luau hand" "play.luau official" "play.luau open" "play.luau unproven" \
	"play.luau walk touch" "play.luau full noimg" "play.luau false nomesh" "published.luau locked" "published.luau full" "store.luau" \
	"play.luau walk from=c2" "play.luau full from=c3" "play.luau false from=c4" "play.luau hand from=c4b" \
	"play.luau full from=c4b" "play.luau walk from=c5" "play.luau walk from=c6" \
	"play.luau full role=daughter" "play.luau full role=son" \
	"ten.luau door" "ten.luau cellar" "ten.luau throw" "ten.luau past" "ten.luau place" "ten.luau medals" \
	"coop2.luau able" "coop2.luau late" "coop2.luau host" "coop2.luau hunt" \
	"coop3.luau door" "coop3.luau wait" "coop3.luau eyes" "coop3.luau late" "coop3.luau gone" \
	"together.luau 1" "together.luau 2" "together.luau 3" "fuzz.luau" "rate.luau" \
	"ghost.luau" "hide.luau" "head.luau" "lab6.luau" "reach.luau" "saves.luau" "chk.luau" "chk3.luau" |
	xargs -P 4 -I{} bash -c 'one "{}"' | tee -a "$log"
bad=$(grep -c "^PROBLEM" "$log")
echo "$(grep -c "^ok\|^PROBLEM" "$log") tests, $bad with a problem"
rm "$log"
[ "$bad" -eq 0 ]
