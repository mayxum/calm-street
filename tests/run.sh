#!/bin/sh
# sh tests/run.sh <a program that runs several .luau files as one>, from the folder above. Fails when a case does.
# Cases that start with opt_ run with the experiment KEEP_LANE on.
host=${1:?}; mod=${MOD:-calm_streets.luau}; t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# what the script remembers, for the test that nothing is left behind
extra='debugtables = function() return { people, held, sent, stood_down } end'
{ cat "$mod"; echo "$extra"; } > "$t/mod.luau"
sed 's/^local KEEP_LANE = false/local KEEP_LANE = true/' "$t/mod.luau" > "$t/opt.luau"
cmp -s "$t/mod.luau" "$t/opt.luau" && { echo "KEEP_LANE is not off"; exit 1; }
p() { cygpath -m "$1"; }
one() { m=mod; case $1 in opt_*) m=opt;; esac; echo "CASE = \"$1\"" > "$t/$1.luau"; "$host" "$(p "$t/$1.luau")" tests/world.luau "$(p "$t/$m.luau")" tests/cases.luau; }
all=$(one list | tr -d "\r"); n=0; bad=0
for c in $all; do
	n=$((n+1))
	if one "$c" > "$t/out" 2>&1; then grep -v '^ok' "$t/out"; else bad=$((bad+1)); echo "FAILED $c: $(cat "$t/out")"; fi
done
echo "$n cases, $bad failed"
[ "$n" -gt 0 ] && [ "$bad" -eq 0 ]
