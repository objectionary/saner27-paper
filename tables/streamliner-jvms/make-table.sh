#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

(
    printf '\\begin{tabularx}{\\linewidth}{X|>{\\ttfamily}r>{\\ttfamily}r|>{\\ttfamily}r>{\\ttfamily}r|>{\\ttfamily}r>{\\ttfamily\\arraybackslash}r}\n'
    printf '\\toprule\n'
    printf 'Benchmark'
    c=0
    columns=$(grep -o ' ' <<< "${VERSIONS}" | wc -l)
    for version in ${VERSIONS}; do
        printf ' & \\multicolumn{2}{c%s}{%s %s} ' "$(if [ "${c}" -lt "${columns}" ]; then printf '|'; fi)" "${SDK}" "${version}"
        c=$(( c + 1 ))
    done
    printf '\\\\\n'
    for version in ${VERSIONS}; do
        printf ' & {\\rmfamily Ratio} & {\\rmfamily RSD}'
    done
    printf '\\\\\n'
    printf '\\midrule\n'
    while IFS= read -r bench; do
        printf '  \\texttt{%s} ' "${bench}"
        c=0
        for version in ${VERSIONS}; do
            ln=$(grep -F "${bench}," "${version}.csv")
            ms=$(echo "${ln}" | cut -f2 -d,)
            ms_rsd=$(echo "${ln}" | cut -f3 -d,)
            opt=$(echo "${ln}" | cut -f4 -d,)
            opt_rsd=$(echo "${ln}" | cut -f5 -d,)
            if awk "BEGIN {exit !(${ms} > 0)}"; then
                printf ' & %s & %0.2f\\%% ' \
                    "$(ratio "$(perl -E "say ${opt} / ${ms}")")" \
                    "$(perl -E "say (${opt_rsd} + ${ms_rsd})/2")"
            else
                printf ' & \\multicolumn{2}{c%s}{\\texttt{n/a}}' "$(if [ "${c}" -lt "${columns}" ]; then printf '|'; fi)"
            fi
            c=$(( c + 1 ))
        done
        printf '\\\\\n'
    done < <(cut -f1 -d, "$(head -2 versions.txt | tail -1).csv" | sort)
    printf '\\bottomrule\n'
    printf '\\end{tabularx}\n'
) > "${tex}"
