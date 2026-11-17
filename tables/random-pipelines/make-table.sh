#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# One row per random program, from the rows the trials wrote. The paper quotes
# the totals in prose instead of printing this table, which exists so that a
# reader of the repository can see each program on its own.

tex=$1

csvs=()
for run in ${RUNS}; do
    csvs+=("runs/${run}+${PIPELINES}.csv")
done

(
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{l|r|r|r|r|r|X}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} 'Program & Pipes & Ops & Fused & \\(\\Delta\\)Ops & Sec. & Outcome\\\\\n'
    ${PRINTF} '\\midrule\n'
    while IFS=, read -r n pipes values covered fused before after mismatches broken seconds faults; do
        [ -z "${n}" ] && continue
        if [ "${mismatches}" -gt 0 ]; then
            outcome="\\textcolor{red}{${mismatches} of ${values} values changed}"
        else
            outcome="\\textcolor{DarkGreen}{${values} values preserved}"
        fi
        if [ "${broken}" -gt 0 ]; then
            outcome="${outcome}, \\textcolor{red}{${broken} rejected (${faults//;/, })}"
        fi
        ${PRINTF} '  %s & %d & %d & %d & %d & %d & %s\\\\\n' \
            "${n%%+*}" "${pipes}" "${covered}" "${fused}" \
            "$((before - after))" "${seconds}" "${outcome}"
    done < <(cat "${csvs[@]}" | sort)
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
) > "${tex}"

echo "Rendered ${tex} from $(cat "${csvs[@]}" | ${GREP} -c .) programs"
