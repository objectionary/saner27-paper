#!/bin/bash
# SPDX-FileCopyrightText: Copyright (c) Yegor Bugayenko, 2025
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

(
    printf "\\begin{tabularx}{\\linewidth}{X|rr|rr|rr}"
    printf "\\toprule"
    printf "& \\multicolumn{6}{c}{%s} \\\\" "${SDK}"
    printf "Benchmark "
    for jvm in ${JVMS}; do
        printf " & \\multicolumn{2}{c}{%s} " "${jvm}"
    done
    printf "\\\\"
    printf "\\midrule"
    while IFS= read -r bench; do
        printf "  \\\\texttt{%s} " "${bench}"
        for jvm in ${JVMS}; do
            ln=$(grep "${bench}," "${jvm}.csv")
            ms=$(echo "${ln}" | cut -f2 -d,)
            ms_rsd=$(echo "${ln}" | cut -f3 -d,)
            opt=$(echo "${ln}" | cut -f4 -d,)
            opt_rsd=$(echo "${ln}" | cut -f5 -d,)
            if awk "BEGIN {exit !(${ms} > 0.001)}"; then
                printf " & %s & \\\\(\\\\pm\\\\)\\\\texttt{%0.2f\\\\%%} " \
                    "$(ratio "$(perl -E "say ${opt} / ${ms}")")" \
                    "$(perl -E "say (${opt_rsd} + ${ms_rsd})/2")"
            else
                printf " & \\multicolumn{2}{c}{\\(\\infty\\)} "
            fi
        done
        printf "\\\\"
    done < <(cut -f1 -d, "$(head -1 jvms.txt).csv" | sort)
    printf "\\bottomrule"
    printf "\\end{tabularx}"
) > "${tex}"
