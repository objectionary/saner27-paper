#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

key=$(head -1 jvms.txt | awk '{print $4 "-" $2}')

(
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{X|>{\\ttfamily}r>{\\ttfamily}r|>{\\ttfamily}r>{\\ttfamily\\arraybackslash}r}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} 'Benchmark & \\multicolumn{2}{c|}{Streamliner} & \\multicolumn{2}{c}{\\hone{}}\\\\\n'
    ${PRINTF} ' & {\\scshape Ratio} & \\(\\pm\\)RSD & {\\scshape Ratio} & \\(\\pm\\)RSD\\\\\n'
    ${PRINTF} '\\midrule\n'
    while IFS= read -r ln; do
        [ -z "${ln}" ] && continue
        bench=$(echo "${ln}" | cut -f1 -d,)
        ms=$(echo "${ln}" | cut -f2 -d,)
        ms_rsd=$(echo "${ln}" | cut -f3 -d,)
        sopt=$(echo "${ln}" | cut -f4 -d,)
        sopt_rsd=$(echo "${ln}" | cut -f5 -d,)
        hopt=$(echo "${ln}" | cut -f6 -d,)
        hopt_rsd=$(echo "${ln}" | cut -f7 -d,)
        ${PRINTF} '  \\texttt{%s}' "${bench}"
        if awk "BEGIN {exit !(${ms} > 0 && ${sopt} > 0)}"; then
            ${PRINTF} ' & %s & %s' \
                "$(ratio "$(perl -E "say ${sopt} / ${ms}")")" \
                "$(per "$(perl -E "say (${sopt_rsd} + ${ms_rsd})/2")")"
        else
            ${PRINTF} ' & \\multicolumn{2}{c|}{\\texttt{n/a}}'
        fi
        if awk "BEGIN {exit !(${ms} > 0 && ${hopt} > 0)}"; then
            ${PRINTF} ' & %s & %s' \
                "$(ratio "$(perl -E "say ${hopt} / ${ms}")")" \
                "$(per "$(perl -E "say (${hopt_rsd} + ${ms_rsd})/2")")"
        else
            ${PRINTF} ' & \\multicolumn{2}{c}{\\texttt{n/a}}'
        fi
        ${PRINTF} '\\\\\n'
    done < "csvs/${key}.csv"
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
) > "${tex}"
