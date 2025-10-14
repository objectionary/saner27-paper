#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

csvs=$(find adiffs/ -name '*.csv')
max=$(wc -l < jvms.txt)
now=$(echo "$csvs" | wc -l)
more=$(( max - now ))
while [ "${more}" -gt 0 ]; do
    csvs=$(printf '%s\n%s\n' "${csvs}" "$(echo "${csvs}" | tail -1)")
    more=$(( more - 1 ))
done

(
    printf '\\begin{tabularx}{\\linewidth}{X|lrr|lrr}\n'
    printf '\\toprule\n'
    printf 'Vendor & JVM & Ratio & RSD & JVM & Ratio & RSD \\\\\n'
    printf '\\midrule\n'
    (
        while IFS= read -r d; do
            j=$(basename "${d}")
            j=${j%.*}
            if ! grep -q "${j}" jvms.txt; then
                continue
            fi
            jvm=$(grep "${j}" jvms.txt | cut -f1 -d' ')
            before_v=$(grep "${j}" jvms.txt | cut -f3 -d' ')
            after_v=$(grep "${j}" jvms.txt | cut -f4 -d' ')
            loop_before=$(cut -f2 -d',' "${d}")
            loop_before_rsd=$(cut -f3 -d',' "${d}")
            map_before=$(cut -f4 -d',' "${d}")
            map_before_rsd=$(cut -f5 -d',' "${d}")
            loop_after=$(cut -f6 -d',' "${d}")
            loop_after_rsd=$(cut -f7 -d',' "${d}")
            map_after=$(cut -f8 -d',' "${d}")
            map_after_rsd=$(cut -f9 -d',' "${d}")
            printf '    %s & %s & %s & \\texttt{\\(\\pm\\)%0.2f\\%%} & %s & %s & \\texttt{\\(\\pm\\)%0.2f\\%%} \\\\ \n' \
                "${jvm}" \
                "${before_v}" \
                "$(ratio "$(perl -E "say ${map_before} / ${loop_before}")")" "$(perl -E "say ${map_before_rsd} + ${loop_before_rsd}")" \
                "${after_v}" \
                "$(ratio "$(perl -E "say ${map_after} / ${loop_after}")")" "$(perl -E "say ${map_after_rsd} + ${loop_after_rsd}")"
        done <<< "${csvs}"
    ) | sort
    printf '\\bottomrule\n'
    printf '\\end{tabularx}\n'
) > "${tex}"
