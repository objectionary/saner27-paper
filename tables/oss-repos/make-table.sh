#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

# Print integer in thousands, e.g. 3412 becomes 3.4k.
kilo() {
    local n=$1
    if [ "${n}" -ge 1000 ]; then
        perl -E "printf('%.1fk', ${n} / 1000)"
    else
        ${PRINTF} '%d' "${n}"
    fi
}

# The share of a Hone-enabled build that Hone itself takes, in percents.
share() {
    local compile=$1 hone=$2
    if [ -z "${compile}" ] || ! awk "BEGIN {exit !(${compile} + ${hone} > 0)}"; then
        ${PRINTF} '\\texttt{--}'
    else
        per "$(perl -E "say(${hone} / (${compile} + ${hone}) * 100)")" 0
    fi
}

# Percentage change in bytecode operations, before fusion to after.
delta() {
    local b=$1 a=$2
    if [ -z "${b}" ] || ! awk "BEGIN {exit !(${b} > 0)}"; then
        ${PRINTF} '\\texttt{--}'
    else
        per "$(perl -E "say((${a} - ${b}) / ${b} * 100)")"
    fi
}

# How many of the runs that were green before fusion were still green after it.
# A repository whose suite was already red gets no denominator, since it says
# nothing about the rewrite; one that broke only after fusion reads 0/N and is
# coloured, because that is the regression the narrative claims never happened.
green() {
    local passed=$1 attempted=$2
    if [ -z "${attempted}" ] || [ "${attempted}" -eq 0 ]; then
        ${PRINTF} '\\texttt{--}'
    elif [ "${passed}" -eq "${attempted}" ]; then
        ${PRINTF} '%s/%s' "${passed}" "${attempted}"
    else
        ${PRINTF} '\\textcolor{DarkRed}{%s/%s}' "${passed}" "${attempted}"
    fi
}

slugs=()
names=()
shas=()
while read -r repo sha _; do
    [ -z "${repo}" ] && continue
    slugs+=("$(echo "${repo}" | ${SED} 's:/:_:g')")
    names+=("${repo}")
    shas+=("${sha}")
done < <(head -"${REPOS:-1}" projects.txt)

(
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{X|l|>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r|>{\\ttfamily}c|>{\\ttfamily}r>{\\ttfamily\\arraybackslash}r}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} 'Repository & Hash & {\\normalfont{}LoC} & {\\normalfont{}Classes} & {\\normalfont{}Streams} & {\\normalfont{}Edits} & {\\normalfont{}\\(\\Delta\\)Insn} & {\\normalfont{}\\hone{}} & {\\normalfont{}\\(\\%%\\)\\hone{}} & {\\normalfont{}Green} & {\\normalfont{}Ratio} & \\(\\pm\\){\\normalfont{}RSD}\\\\\n'
    ${PRINTF} '\\midrule\n'
    for ((i = 0; i < ${#slugs[@]}; i++)); do
        csv="csvs/${slugs[i]}.csv"
        [ -f "${csv}" ] || continue
        IFS=, read -r repo loc classes streams edits before before_rsd after after_rsd hone opsbefore opsafter compile attempted passed _ < "${csv}"
        ${PRINTF} '  \\texttt{%s} & \\texttt{%s}' "${names[i]}" "${shas[i]:0:7}"
        if [ -n "${before}" ] && awk "BEGIN {exit !(${before} > 0)}"; then
            ${PRINTF} ' & %s & %s & %s & %s & %s & %s & %s & %s & %s & %s' \
                "$(kilo "${loc}")" "${classes}" "${streams}" "${edits}" \
                "$(delta "${opsbefore}" "${opsafter}")" \
                "$(${PRINTF} '%.0fs' "${hone:-0}")" \
                "$(share "${compile}" "${hone:-0}")" \
                "$(green "${passed}" "${attempted}")" \
                "$(ratio "$(perl -E "say ${after} / ${before}")")" \
                "$(per "$(perl -E "say((${before_rsd} + ${after_rsd}) / 2)")")"
        else
            ${PRINTF} ' & \\multicolumn{7}{c}{\\texttt{n/a}} & %s & \\multicolumn{2}{c}{\\texttt{n/a}}' \
                "$(green "${passed}" "${attempted}")"
        fi
        ${PRINTF} '\\\\\n'
    done
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
) > "${tex}"
