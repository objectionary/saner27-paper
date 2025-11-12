#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

(
    printf '\\begin{tabularx}{\\linewidth}{X|>{\\ttfamily}r|>{\\ttfamily}r|>{\\ttfamily\\arraybackslash}r}\n'
    printf '\\toprule\n'
    printf 'Benchmark'
    c=0
    columns=$(grep -o ' ' <<< "${VERSIONS}" | wc -l)
    for version in ${VERSIONS}; do
        printf ' & \\multicolumn{1}{c%s}{%s %s} ' "$(if [ "${c}" -lt "${columns}" ]; then printf '|'; fi)" "${SDK}" "${version}"
        c=$(( c + 1 ))
    done
    printf '\\\\\n'
    printf '\\midrule\n'
    while IFS= read -r xln; do
        bench=$(echo "${xln}" | cut -f1 -d,)
        phase=$(echo "${xln}" | cut -f2 -d,)
        printf '  \\texttt{%s} (%s \\streamliner{}) ' "${bench}" "${phase}"
        for version in ${VERSIONS}; do
            ln=$(grep -F "${bench},${phase}," "${version}.csv")
            jit=$(echo "${ln}" | cut -f3 -d,)
            if [ "${jit}" = "true" ]; then
                printf ' & \\textcolor{DarkGreen}{was} '
            elif [ "${jit}" = "false" ]; then
                printf ' & \\textcolor{DarkRed}{wasn'\''t} '
            else
                echo "Broken line in the CSV: ${ln}"
                exit 1
            fi
        done
        printf '\\\\\n'
    done < <(sort "$(head -2 versions.txt | tail -1).csv")
    printf '\\bottomrule\n'
    printf '\\end{tabularx}\n'
) > "${tex}"
