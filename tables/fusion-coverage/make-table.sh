#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The coverage matrix, one row per sink-free operation. The first group of
# columns asks the question on each stream shape, with a plain lambda as the
# argument; the second asks it again, on the shape where the operation is most
# at home, with the argument written the other three ways an operation may
# receive one.
#
# A cell the JDK does not have is left blank rather than marked, since "no
# rule fuses it" and "no such method exists" are different answers and only
# the first is about Hone.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

rows=$(cat runs/*.csv | sort)

# The rows, in the order tex/background.tex introduces the operations, rather
# than in whatever order the probes happen to sort. An operation the probes
# measured but this list forgets would vanish from the table silently, so the
# list is checked against the data instead of trusted.
ORDER=(map filter peek distinct skip dropWhile flatMap mapMulti
    mapToInt mapToLong mapToDouble mapToObj boxed asLongStream asDoubleStream)
missing=$(echo "${rows}" | awk -F, -v known="${ORDER[*]}" '
    BEGIN { split(known, list, " "); for (i in list) { ok[list[i]] = 1 } }
    !ok[$2] && !seen[$2]++ { print $2 }')
if [ -n "${missing}" ]; then
    echo "these probed operations have no row in this table: ${missing}" >&2
    exit 1
fi

# The mark for one cell, looked up by operation, shape, argument, and the kind
# of neighbour it was measured beside:
mark() {
    echo "${rows}" | awk -F, -v o="$1" -v s="$2" -v a="$3" -v b="${4:-mixed}" '
        $2 == o && $3 == s && $4 == a && $5 == b {
            if ($8 == "fused") { printf "\\(\\bullet\\)" }
            else if ($8 == "intact") { printf "\\(\\circ\\)" }
            else { printf "\\textcolor{red}{\\(\\times\\)}" }
            found = 1
        }
        END { if (!found) { printf " " } }'
}

(
    ${PRINTF} '\\begin{tabular}{l|cccc|ccc|c}\n'
    ${PRINTF} '\\toprule\n'
    ${PRINTF} '& \\multicolumn{4}{c|}{Stream shape} & \\multicolumn{3}{c|}{Argument shape} & \\\\\n'
    ${PRINTF} 'Operation & Obj. & Int & Long & Dbl. & Capt. & Ref. & Obj. & Alike\\\\\n'
    ${PRINTF} '\\midrule\n'
    while read -r operation; do
        [ -n "${operation}" ] || continue
        ${PRINTF} '  \\ff{%s()}' "${operation}"
        for shape in Stream Int Long Double; do
            ${PRINTF} ' & %s' "$(mark "${operation}" "${shape}" lambda)$(mark "${operation}" "${shape}" none)"
        done
        # The argument columns are read on whichever shape carries them, since
        # only one shape of each operation was probed for the argument:
        for argument in capturing methodref object; do
            cell=' '
            for shape in Stream Int Long Double; do
                found=$(mark "${operation}" "${shape}" "${argument}")
                [ "${found}" = ' ' ] || cell=${found}
            done
            ${PRINTF} ' & %s' "${cell}"
        done
        ${PRINTF} ' & %s' \
            "$(mark "${operation}" Stream lambda alike)$(mark "${operation}" Stream none alike)"
        ${PRINTF} '\\\\\n'
    done < <(${PRINTF} '%s\n' "${ORDER[@]}")
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabular}\n'
) > "${tex}"

echo "Rendered ${tex} from $(echo "${rows}" | ${GREP} -c .) cells"
