#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

# shellcheck disable=SC1091
source ../functions.sh

v=$(basename "${csv}")
v=${v%.*}

mkdir -p "$(dirname "${csv}")"

# The score of one JMH row in one results file. A missing row means the file
# was collected by an older harness, or that the JVM died before JMH could
# write the row, so we stop instead of averaging a hole away.
score() {
    local s
    s=$(${GREP} -F "$2" "$1" | cut -f5 -d,)
    if [ -z "${s}" ]; then
        echo "no '$2' row in $1, so that run did not finish or predates the current harness, and must be re-measured" >&2
        exit 1
    fi
    ${PRINTF} '%s' "${s}"
}

# The score of one JMH row, or nothing when the row is absent. The
# interpreted regime measures only the fusible benchmarks, so a row
# missing there means "not measured under -Xint", not "stale data".
maybe() {
    ${GREP} -F "$2" "$1" | cut -f5 -d, || true
}

# The error JMH reports for one row of one results file, as a share of the
# score it stands beside. JMH writes NaN there when the run left it too few
# samples to estimate one, and such a row is dropped rather than read as a
# zero, since "not measured" and "no spread" are not the same claim.
jitter() {
    ${GREP} -F "$2" "$1" | awk -F, '$6 != "NaN" && $5 > 0 { print $6 / $5 }'
}

# The benchmark list is the union over every results file rather than the
# first one. A benchmark whose JVM ran out of memory leaves no row behind, so
# taking the list from one file would drop it from the table as though it had
# never been asked for, while the union names it and "score" above stops.
benches=$(${FIND} bases hones -name "*+${v}.csv" -exec "${GREP}" -h -F 'sabj25.Main.' {} + \
    | cut -f1 -d, | tr -d '"' | ${SED} 's/^sabj25.Main.//' | ${GREP} -v ':' | sort -u)

(
    while IFS= read -r bench; do
        ms=()
        hopt=()
        cms=()
        chopt=()
        tms=()
        thopt=()
        ims=()
        ihopt=()
        alloc=()
        halloc=()
        while IFS= read -r f; do
            ms+=("$(score "${f}" "sabj25.Main.${bench}\"")")
            alloc+=("$(score "${f}" "sabj25.Main.${bench}:gc.alloc.rate.norm\"")")
        done < <(${FIND} bases -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            hopt+=("$(score "${f}" "sabj25.Main.${bench}\"")")
            halloc+=("$(score "${f}" "sabj25.Main.${bench}:gc.alloc.rate.norm\"")")
        done < <(${FIND} hones -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            cms+=("$(score "${f}" "sabj25.Main.${bench}\"")")
        done < <(${FIND} bases-cold -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            chopt+=("$(score "${f}" "sabj25.Main.${bench}\"")")
        done < <(${FIND} hones-cold -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            tms+=("$(score "${f}" "sabj25.Main.${bench}\"")")
        done < <(${FIND} bases-tuned -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            thopt+=("$(score "${f}" "sabj25.Main.${bench}\"")")
        done < <(${FIND} hones-tuned -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            s=$(maybe "${f}" "sabj25.Main.${bench}\"")
            if [ -n "${s}" ]; then
                ims+=("${s}")
            fi
        done < <(${FIND} bases-int -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            s=$(maybe "${f}" "sabj25.Main.${bench}\"")
            if [ -n "${s}" ]; then
                ihopt+=("${s}")
            fi
        done < <(${FIND} hones-int -name "*+${v}.csv" | sort)
        # The warm files alone, though the interval this bounds stands beside
        # the Cold column too. The cold regime times one invocation per fork,
        # so the samples JMH averages there are whole forks and the error it
        # prints over them is the spread between processes, which the ratio
        # already carries, rather than the spread inside a run, which the
        # ratio leaves out and this number is here to size:
        jerr=0
        while IFS= read -r f; do
            r=$(jitter "${f}" "sabj25.Main.${bench}\"")
            if [ -n "${r}" ] && awk "BEGIN {exit !(${r} > ${jerr})}"; then
                jerr=${r}
            fi
        done < <(${FIND} bases-tuned hones-tuned -name "*+${v}.csv" | sort)
        read -r clo chi <<< "$(interval "${cms[*]}" "${chopt[*]}")"
        read -r wlo whi <<< "$(interval "${tms[*]}" "${thopt[*]}")"
        if [ "${#ims[@]}" -gt 0 ] && [ "${#ihopt[@]}" -gt 0 ]; then
            read -r ilo ihi <<< "$(interval "${ims[*]}" "${ihopt[*]}")"
            iavg=$(average "${ims[@]}")
            irsd=$(rsd "${ims[@]}")
            ihavg=$(average "${ihopt[@]}")
            ihrsd=$(rsd "${ihopt[@]}")
        else
            ilo=0 ihi=0 iavg=0 irsd=0 ihavg=0 ihrsd=0
        fi
        ${PRINTF} '%s,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f,%f\n' "${bench}" \
            "$(average "${ms[@]}")" "$(rsd "${ms[@]}")" \
            "$(average "${hopt[@]}")" "$(rsd "${hopt[@]}")" \
            "$(average "${cms[@]}")" "$(rsd "${cms[@]}")" \
            "$(average "${chopt[@]}")" "$(rsd "${chopt[@]}")" \
            "$(average "${tms[@]}")" "$(rsd "${tms[@]}")" \
            "$(average "${thopt[@]}")" "$(rsd "${thopt[@]}")" \
            "$(average "${alloc[@]}")" "$(average "${halloc[@]}")" \
            "${clo}" "${chi}" "${wlo}" "${whi}" \
            "${iavg}" "${irsd}" "${ihavg}" "${ihrsd}" \
            "${ilo}" "${ihi}" "${jerr}"
    done <<< "${benches}"
) > "${csv}"
