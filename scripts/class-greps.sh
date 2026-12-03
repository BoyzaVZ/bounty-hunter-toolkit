#!/usr/bin/env bash
# Grep recipes for the 10 smart-contract audit classes (see docs/workflow.md Step 5).
# Usage: ./class-greps.sh [contracts-dir]   (default: contracts/)
# These find CANDIDATES. Only reading the code proves anything.
set -u
SRC="${1:-contracts/}"

echo "== C1 accounting desync =="
grep -rn "totalSupply\|totalShares\|totalAssets\|totalDebt\|cumulativeReward\|rewardPerShare" "$SRC"
grep -rn "\breturn\b" "$SRC" -B3 | grep -B3 "if\b"

echo "== C2 access control =="
grep -rn "function vote\|function poke\|function reset\|function update\|function claim\|function harvest" "$SRC" -A2
grep -rn "_requireOwned\|ownerOf\|_isApprovedOrOwner\|_checkAuthorized" "$SRC" -B5
grep -rn "modifier\b" "$SRC" -A8 | grep -B3 "if (" | grep -v "require\|revert"
grep -rn "function initialize\b" "$SRC" -A3; grep -rn "_disableInitializers()" "$SRC"

echo "== C3 incomplete paths =="
grep -rn "function place_\|function create_\|function add_\|function open_" "$SRC" -A5
grep -rn "function update_\|function modify_\|function cancel_" "$SRC" -A5
grep -rn "function deposit\|function mint\|function withdraw\|function redeem" "$SRC" -A10

echo "== C4 off-by-one =="
grep -rn "Period\|Epoch\|Round\|Deadline" "$SRC" -A3 | grep "[<>][^=]"
grep -rn "\bbreak\b" "$SRC" -B10
grep -rn "\.length\s*-\s*1\|i\s*<=\s*.*\.length\b" "$SRC"

echo "== C5 oracle =="
grep -rn "latestRoundData" "$SRC" -A5 | grep -v "updatedAt\|timestamp"
grep -rn "getPriceUnsafe\|getPrice\b" "$SRC" -A8 | grep -v "conf\|confidence"
grep -rn "secondsAgo\|TWAP\|cardinality\|getReserves\|getAmountsOut\|slot0\b" "$SRC" -A5

echo "== C6 ERC-4626 =="
grep -rn "function transfer\|function transferFrom" "$SRC" -A15
grep -rn "_decimalsOffset\|virtual.*shares" "$SRC"

echo "== C7 reentrancy =="
grep -rn "\.call{value\|safeTransfer\|transfer(" "$SRC" -B10 | grep -v "require\|revert"
grep -rn "function withdraw\|function redeem\|function claim" "$SRC" -A2 | grep -v "nonReentrant"
grep -rn "tload\|tstore" "$SRC" -B3 -A3

echo "== C9 signature replay =="
grep -rn "ecrecover\|ECDSA\.recover" "$SRC" -B20
grep -rn "nonce\|_nonces\|nonces\[" "$SRC"
grep -rn "block.chainid\|chainId" "$SRC"

echo "== C10 proxy / upgrade =="
grep -rn "function initialize\b\|_disableInitializers\|initializer" "$SRC"
grep -rn "delegatecall\b" "$SRC" -B3 -A5
grep -rn "0x360894\|EIP1967\|_IMPLEMENTATION_SLOT" "$SRC"
