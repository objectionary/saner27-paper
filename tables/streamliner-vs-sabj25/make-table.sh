#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

key=$(head -1 jvms.txt | awk '{print $4 "-" $2}')

(
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{X|l}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} 'Benchmark & Streamliner outcome\\\\\n'
    ${PRINTF} '\\midrule\n'
    while IFS= read -r ln; do
        [ -z "${ln}" ] && continue
        bench=$(echo "${ln}" | cut -f1 -d,)
        reason=$(echo "${ln}" | cut -f2- -d,)
        case "${reason}" in
            ok) outcome='\textcolor{DarkGreen}{transformed}' ;;
            *precision*) outcome='rejected: precision loss' ;;
            *'TO DO'*) outcome='rejected: unsupported feature' ;;
            *) outcome='rejected: analysis error' ;;
        esac
        ${PRINTF} '  \\texttt{%s} & %s\\\\\n' "${bench}" "${outcome}"
    done < <(sort "strms/${key}.methods")
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
) > "${tex}"
