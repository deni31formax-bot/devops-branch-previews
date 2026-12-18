#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
p=./preview.sh
$p up main
$p up feature/catalog
a=$($p show main)
b=$($p show feature/catalog)
[[ $a == *"Catalog v1"* && $b == *"Catalog v2"* ]]
echo "PASS: both versions available"
$p up main
[[ $a == "$($p show main)" ]]
echo "PASS: main unchanged"
rc=0
$p up missing || rc=$?
[[ $rc == 3 && $a == "$($p show main)" && $b == "$($p show feature/catalog)" ]]
echo "PASS: missing branch rejected (exit $rc), both containers unchanged"
$p down main
if $p show main; then exit 1; fi
after=$($p show feature/catalog)
echo "$after"
[[ $b == "$after" ]]
echo "PASS: main removed, feature/catalog unchanged"
