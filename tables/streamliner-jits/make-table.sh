#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

(
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{X|>{\\ttfamily}r|>{\\ttfamily}r|>{\\ttfamily\\arraybackslash}r}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} 'Benchmark'
    c=0
    columns=$(${GREP} -o ' ' <<< "${VERSIONS}" | wc -l)
    for version in ${VERSIONS}; do
        ${PRINTF} ' & \\multicolumn{1}{c%s}{%s %s} ' "$(if [ "${c}" -lt "${columns}" ]; then ${PRINTF} '|'; fi)" "${SDK}" "${version}"
        c=$(( c + 1 ))
    done
    ${PRINTF} '\\\\\n'
    ${PRINTF} '\\midrule\n'
    while IFS= read -r xln; do
        bench=$(echo "${xln}" | cut -f1 -d,)
        phase=$(echo "${xln}" | cut -f2 -d,)
        ${PRINTF} '  \\texttt{%s} (%s \\streamliner{}) ' "${bench}" "${phase}"
        for version in ${VERSIONS}; do
            ln=$(${GREP} -F "${bench},${phase}," "${version}.csv")
            jit=$(echo "${ln}" | cut -f3 -d,)
            if [ "${jit}" = "true" ]; then
                ${PRINTF} ' & \\textcolor{DarkGreen}{was} '
            elif [ "${jit}" = "false" ]; then
                ${PRINTF} ' & \\textcolor{DarkRed}{wasn'\''t} '
            else
                echo "Broken line in the CSV: ${ln}"
                exit 1
            fi
        done
        ${PRINTF} '\\\\\n'
    done < <(sort "$(head -2 versions.txt | tail -1).csv")
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
) > "${tex}"
