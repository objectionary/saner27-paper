#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

keys=()
labels=()
while IFS= read -r ln; do
    [ -z "${ln}" ] && continue
    name=$(echo "${ln}" | awk '{print $1}')
    suffix=$(echo "${ln}" | awk '{print $2}')
    version=$(echo "${ln}" | awk '{print $4}')
    keys+=("${version}-${suffix}")
    labels+=("${name} ${version}")
done < <(head -"${VENDORS:-1}" jvms.txt)
jvms=${#keys[@]}

benches=$(cut -f1 -d, "csvs/${keys[0]}.csv" | sort -u)

(
    spec='X'
    for ((i = 0; i < jvms; i++)); do
        if [ "$((i + 1))" -lt "${jvms}" ]; then
            spec="${spec}|>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r"
        else
            spec="${spec}|>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily\\arraybackslash}r"
        fi
    done
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{%s}\n' "${spec}"
    ${PRINTF} '\\toprule\n'
    ${PRINTF} 'Benchmark'
    for ((i = 0; i < jvms; i++)); do
        if [ "$((i + 1))" -lt "${jvms}" ]; then
            ${PRINTF} ' & \\multicolumn{3}{c|}{%s}' "${labels[i]}"
        else
            ${PRINTF} ' & \\multicolumn{3}{c}{%s}' "${labels[i]}"
        fi
    done
    ${PRINTF} '\\\\\n'
    for ((i = 0; i < jvms; i++)); do
        ${PRINTF} ' & {\\normalfont{}Cold} & {\\normalfont{}Warm} & \\(\\pm\\){\\normalfont{}RSD}'
    done
    ${PRINTF} '\\\\\n'
    ${PRINTF} '\\midrule\n'
    while IFS= read -r bench; do
        [ -z "${bench}" ] && continue
        ${PRINTF} '  \\texttt{%s}' "${bench}"
        for ((i = 0; i < jvms; i++)); do
            ln=$(${GREP} "^${bench}," "csvs/${keys[i]}.csv" || true)
            cms=$(echo "${ln}" | cut -f6 -d,)
            cms_rsd=$(echo "${ln}" | cut -f7 -d,)
            chopt=$(echo "${ln}" | cut -f8 -d,)
            chopt_rsd=$(echo "${ln}" | cut -f9 -d,)
            tms=$(echo "${ln}" | cut -f10 -d,)
            tms_rsd=$(echo "${ln}" | cut -f11 -d,)
            thopt=$(echo "${ln}" | cut -f12 -d,)
            thopt_rsd=$(echo "${ln}" | cut -f13 -d,)
            if [ "$((i + 1))" -lt "${jvms}" ]; then
                bar='|'
            else
                bar=''
            fi
            if [ -n "${tms}" ] && awk "BEGIN {exit !(${tms} > 0)}" \
                && [ -n "${cms}" ] && awk "BEGIN {exit !(${cms} > 0)}"; then
                ${PRINTF} ' & %s & %s & %s' \
                    "$(ratio "$(perl -E "say ${chopt} / ${cms}")")" \
                    "$(ratio "$(perl -E "say ${thopt} / ${tms}")")" \
                    "$(per "$(perl -E "say((${tms_rsd} + ${thopt_rsd} + ${cms_rsd} + ${chopt_rsd})/4)")")"
            else
                ${PRINTF} ' & \\multicolumn{3}{c%s}{\\texttt{n/a}}' "${bar}"
            fi
        done
        ${PRINTF} '\\\\\n'
    done <<< "${benches}"
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
) > "${tex}"
