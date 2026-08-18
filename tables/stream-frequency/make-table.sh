#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# The operation-frequency ranking goes into a sibling file, so the paper can
# render it as a separate numbered table next to the per-library one.
case "$(basename "${tex}")" in
    *-compact.tex) opstex="$(dirname "${tex}")/table-ops-compact.tex" ;;
    *)             opstex="$(dirname "${tex}")/table-ops.tex" ;;
esac

# shellcheck disable=SC1091
source ../functions.sh

GREP=${GREP:-grep}
SED=${SED:-sed}
AWK=$(command -v gawk || echo awk)

# How many individual libraries to list before folding the rest into "Others":
TOP=12

slugs=()
while read -r c _; do
    [ -z "${c}" ] && continue
    slugs+=("$(echo "${c}" | ${SED} 's/[.:]/_/g')")
done < <(head -"${CORPUS:-1}" corpus.txt)

pct() {
    if [ "$2" -gt 0 ]; then
        per "$(perl -E "say $1 / $2 * 100")"
    else
        ${PRINTF} '\\texttt{--}'
    fi
}

tclasses=0; tstreams=0; tintops=0; tchains=0; text=0
scanned=0
sorted=$(mktemp)
for slug in "${slugs[@]}"; do
    csv="scans/01+${slug}.csv"
    [ -f "${csv}" ] || continue
    scanned=$((scanned + 1))
    IFS=, read -r artifact version classes streams intops _ _ chains _ ext < "${csv}"
    tclasses=$((tclasses + classes)); tstreams=$((tstreams + streams))
    tintops=$((tintops + intops)); tchains=$((tchains + chains)); text=$((text + ext))
    [ "${intops}" -gt 0 ] || continue
    ${PRINTF} '%d\t%s\t%s\t%d\t%d\t%d\t%d\t%d\n' \
        "${intops}" "${artifact}" "${version}" "${classes}" "${streams}" "${intops}" "${chains}" "${ext}" >> "${sorted}"
done

pclasses=0; pstreams=0; pintops=0; pchains=0; pext=0
rows=""
i=0
listed=0
while IFS=$'\t' read -r _ artifact version classes streams intops chains ext; do
    i=$((i + 1))
    [ "${i}" -le "${TOP}" ] || continue
    listed=$((listed + 1))
    pclasses=$((pclasses + classes)); pstreams=$((pstreams + streams))
    pintops=$((pintops + intops)); pchains=$((pchains + chains)); pext=$((pext + ext))
    rows+=$(${PRINTF} '  \\texttt{%s} & \\texttt{%s} & %d & %d & %d & %d & %d & %s\\\\\n' \
        "${artifact}" "${version}" "${classes}" "${streams}" "${intops}" "${chains}" "${ext}" "$(pct "${ext}" "${chains}")")
    rows+=$'\n'
done < <(sort -t$'\t' -k1,1nr "${sorted}")
rm -f "${sorted}"

oclasses=$((tclasses - pclasses)); ostreams=$((tstreams - pstreams))
ointops=$((tintops - pintops)); ochains=$((tchains - pchains)); oext=$((text - pext))

opsfiles=()
for slug in "${slugs[@]}"; do
    f="scans/01+${slug}.ops"
    [ -f "${f}" ] && opsfiles+=("${f}")
done

{
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{Xl|>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r|>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily\\arraybackslash}r}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} '{\\normalfont{}Library} & {\\normalfont{}Version} & {\\normalfont{}Classes} & {\\normalfont{}Streams} & {\\normalfont{}Ops} & {\\normalfont{}Chains} & {\\normalfont{}Ext} & {\\normalfont{}\\%%Ext}\\\\\n'
    ${PRINTF} '\\midrule\n'
    ${PRINTF} '%s' "${rows}"
    if [ "$((scanned - listed))" -gt 0 ]; then
        ${PRINTF} '  \multicolumn{2}{r|}{Other %d libraries:} & %d & %d & %d & %d & %d & %s\\\\\n' \
            "$((scanned - listed))" \
            "${oclasses}" "${ostreams}" "${ointops}" "${ochains}" "${oext}" "$(pct "${oext}" "${ochains}")"
    fi
    ${PRINTF} '\\midrule\n'
    ${PRINTF} '  \multicolumn{2}{r|}{Total:} & %d & %d & %d & %d & %d & %s\\\\\n' \
        "${tclasses}" "${tstreams}" "${tintops}" "${tchains}" "${text}" "$(pct "${text}" "${tchains}")"
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
} > "${tex}"

{
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{Xl>{\\ttfamily}r>{\\ttfamily\\arraybackslash}r}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} '{\\normalfont{}Operation} & {\\normalfont{}Kind} & {\\normalfont{}Count} & {\\normalfont{}Share}\\\\\n'
    ${PRINTF} '\\midrule\n'
    [ "${#opsfiles[@]}" -gt 0 ] && "${AWK}" -f rank.awk "${opsfiles[@]}"
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
} > "${opstex}"
