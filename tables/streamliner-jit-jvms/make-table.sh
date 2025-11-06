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
    while IFS= read -r bench; do
        printf '  \\texttt{%s} ' "${bench}"
        for version in ${VERSIONS}; do
            ln=$(grep "${bench}," "${version}.csv")
            jit=$(echo "${ln}" | cut -f2 -d,)
            if [ "$jit" = "true" ]; then
              printf ' & + '
            elif [ "$jit" = "false" ]; then
              printf ' & - '
            else
              printf ' & %s ' "${jit}"
            fi
        done
        printf '\\\\\n'
    done < <(cut -f1 -d, "$(head -2 versions.txt | tail -1).csv" | sort)
    printf '\\bottomrule\n'
    printf '\\end{tabularx}\n'
) > "${tex}"
