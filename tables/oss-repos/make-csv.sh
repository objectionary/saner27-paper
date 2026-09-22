#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

# shellcheck disable=SC1091
source ../functions.sh

slug=$(basename "${csv}")
slug=${slug%.*}

mkdir -p "$(dirname "${csv}")"

runs=()
while IFS= read -r f; do
    runs+=("${f}")
done < <(${FIND} runs -name "*+${slug}.csv" | sort)
first=${runs[0]}
IFS=, read -r repo _ loc classes streams edits _ _ _ _ _ opsbefore opsafter _ _ _ < "${first}"

# A run counts as attempted once its suite passed before fusion, since only
# then did the rewrite get a chance to break anything; a repository that was
# already red is not evidence about Hone either way. Of those, "passed" counts
# the ones still green after fusion. Both numbers travel to the table, so the
# average below is read against the denominator it came from rather than
# standing alone as though nothing had been dropped. The last two counts say
# how much of the repository the rewrite never reached: the modules it refused
# outright, and the classes it began and abandoned when the clock ran out.
befores=()
afters=()
hones=()
compiles=()
attempted=0
passed=0
hfails=0
expired=0
for f in "${runs[@]}"; do
    IFS=, read -r _ _ _ _ _ _ b h a bo ao _ _ c hf ex < "${f}"
    if [ -z "${ex}" ]; then
        echo "no count of abandoned classes in ${f}, this data predates the current harness and must be re-measured" >&2
        exit 1
    fi
    hfails=$(( hfails + hf ))
    expired=$(( expired + ex ))
    if [ "${bo}" != "pass" ]; then
        continue
    fi
    attempted=$(( attempted + 1 ))
    if [ "${ao}" = "pass" ]; then
        passed=$(( passed + 1 ))
        befores+=("${b}")
        afters+=("${a}")
        hones+=("${h}")
        compiles+=("${c}")
    fi
done

if [ "${#befores[@]}" -eq 0 ]; then
    ${PRINTF} '%s,%s,%s,%s,%s,0,0,0,0,0,%s,%s,0,%s,%s,%s,%s\n' \
        "${repo}" "${loc}" "${classes}" "${streams}" "${edits}" \
        "${opsbefore}" "${opsafter}" \
        "${attempted}" "${passed}" "${hfails}" "${expired}" > "${csv}"
else
    ${PRINTF} '%s,%s,%s,%s,%s,%f,%f,%f,%f,%f,%s,%s,%f,%s,%s,%s,%s\n' \
        "${repo}" "${loc}" "${classes}" "${streams}" "${edits}" \
        "$(average "${befores[@]}")" "$(rsd "${befores[@]}")" \
        "$(average "${afters[@]}")" "$(rsd "${afters[@]}")" \
        "$(average "${hones[@]}")" "${opsbefore}" "${opsafter}" \
        "$(average "${compiles[@]}")" \
        "${attempted}" "${passed}" "${hfails}" "${expired}" > "${csv}"
fi
