#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The figures tex/results.tex quotes from the differential experiment: how much
# was generated, how much of the grammar it reached, how much of it Hone
# rewrote, which rewritten classes refused to run, and whether any value the
# rest printed changed. The verdict is a whole clause, so that the prose cannot
# claim a clean experiment that the data does not show.

# shellcheck disable=SC1091
source ../functions.sh

quote() {
    ${PRINTF} '%s\\endinput' "$2" > "$1.tex"
    echo "Quote $1: $2"
}

# Only the selected runs of the current size, since the names keep the smaller
# ones and the cache keeps the runs that RUNS leaves out:
csvs=()
opses=()
for run in ${RUNS}; do
    csvs+=("runs/${run}+${PIPELINES}.csv")
    opses+=("javas/${run}+${PIPELINES}.ops")
done
rows=$(cat "${csvs[@]}" | sort)

sum() {
    echo "${rows}" | awk -F, -v c="$1" '{ s += $c } END { printf "%d", s }'
}

quote programs "$(numeral "$(echo "${rows}" | ${GREP} -c .)")"
quote pipelines "$(numeral "$(sum 2)")"
quote values "$(sum 3)"
quote operations "$(cat "${opses[@]}" | sort -u | ${GREP} -c .)"
quote grammar "$(perl ./pipelines.pl --grammar | ${GREP} -c .)"
quote fused "$(sum 5)"
before=$(sum 6)
if [ "${before}" -gt 0 ]; then
    quote cut "$(per "$(perl -E "say((1 - $(sum 7) / ${before}) * 100)")" 0)"
else
    quote cut "$(per 0 0)"
fi

ran=$(sum 3)
broken=$(sum 9)
mismatches=$(sum 8)
quote broken "$(numeral "${broken}")"
quote mismatches "${mismatches}"
# How many classes each fault and each reason for it stopped, summed over the
# programs, as "Fault/reason count" lines:
kinds=$(echo "${rows}" | awk -F, '
    $11 != "-" {
        split($11, list, ";")
        for (i in list) { split(list[i], pair, ":"); n[pair[1]] += pair[2] }
    }
    END { for (kind in n) { printf "%s %d\n", kind, n[kind] } }' | sort)
faults=$(echo "${kinds}" | awk '$1 != "" { sub(/\/.*/, "", $1); seen[$1] = 1 }
    END { for (f in seen) { list[n++] = f }
          for (i = 0; i < n; i++) { printf "%s\\ff{%s}", (i ? " and " : ""), list[i] } }')
quote faults "${faults}"
if [ "${mismatches}" -gt 0 ]; then
    quote verdict "${mismatches} of the ${ran} values compared differed"
elif [ "${broken}" -eq 0 ]; then
    quote verdict "not one of the ${ran} values they print differed"
else
    quote verdict "of the ${ran} values that could be compared, not one differed"
fi

# What became of the classes that did not run, as whole sentences, since the
# reason is worth stating and only the experiment knows whether there is one:
if [ "${broken}" -eq 0 ]; then
    quote rejected 'Every rewritten class loaded and ran.'
else
    if [ "${broken}" -eq 1 ]; then
        opening="One rewritten class did not load at all, raising ${faults}"
    else
        opening="$(numeral "${broken}") rewritten classes did not load at all, raising ${faults}"
    fi
    # What the verifier objected to, in its own terms, one clause per reason:
    reason() {
        case "$1" in
            stack) ${PRINTF} '%s\n' 'because the rewrite never widened the operand stack that \ff{javac} sized for the unfused pipeline' ;;
            frames) ${PRINTF} '%s\n' 'because it left a stack map that no longer describes the code' ;;
            types) ${PRINTF} '%s\n' 'because it left a value the verifier could not type' ;;
            *) ${PRINTF} '%s\n' 'for reasons the harness keeps beside the program that provoked them' ;;
        esac
    }
    clauses=()
    while read -r kind total; do
        [ -n "${kind}" ] || continue
        clauses+=("$(numeral "${total}") $(reason "${kind##*/}")")
    done < <(echo "${kinds}" | sort -k2,2 -rn)
    listed=$(${PRINTF} '%s\n' "${clauses[@]}" | awk '
        { c[n++] = $0 }
        END {
            for (i = 0; i < n; i++) {
                if (i) { printf (i == n - 1 ? (n > 2 ? ", and " : " and ") : ", ") }
                printf "%s", c[i]
            }
        }')
    quote rejected "${opening^}: ${listed}. Our benchmarks never provoke these faults, and that is the argument for generating pipelines rather than curating them: they belong to the rewriter and not to the calculus, and it took code nobody wrote to find them."
fi
