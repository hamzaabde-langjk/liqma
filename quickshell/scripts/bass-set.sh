#!/usr/bin/env bash
# usage: bass-set.sh <gain_db>     e.g. bass-set.sh 6.0   or   bass-set.sh -4.5
# Sets the low-shelf gain of the zephyr bass filter-chain.
gain="${1:-0.0}"

ids=$(pw-cli ls Node 2>/dev/null | awk '
  /^[[:space:]]*id [0-9]+,/ { id = $2; sub(",", "", id) }
  /node.name = "zephyr_bass_(sink|out)"/ { print id }')

for id in $ids; do
  pw-cli s "$id" Props "{ params = [ \"bass:Gain\" $gain ] }" >/dev/null 2>&1
done
