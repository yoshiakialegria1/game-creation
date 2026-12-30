#!/bin/bash
# the same, in the state after 1958: shotb.sh NAME "room4 args" R "x z x z" VIEWS OUT
mkdir -p dump_$1; PARTS=p_$1.json DUMP=dump_$1 timeout 100 tools/bin/lune run room4.luau hide=car hide=bootOpen hide=fireShut hide=iron hide=safeShut hide=doorV hide=Ruth $2 2>&1 | grep -i "warn\|err\|dyed"
python3 near.py p_$1.json q_$1.json $3 $4 && AMB=${AMB:-0.5} PARTS=q_$1.json DUMP=dump_$1 timeout 90 node room4.js "$5" $6
