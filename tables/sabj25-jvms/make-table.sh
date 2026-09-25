#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

# shellcheck disable=SC1091
source ../functions.sh
# shellcheck disable=SC1091
source ./ratios.sh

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
    spec='X|>{\ttfamily}c>{\ttfamily}r'
    for ((i = 0; i < jvms; i++)); do
        if [ "$((i + 1))" -lt "${jvms}" ]; then
            spec="${spec}|>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r"
        else
            spec="${spec}|>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily}r>{\\ttfamily\\arraybackslash}r"
        fi
    done
    ${PRINTF} '\\begin{tabularx}{\\linewidth}{%s}\n' "${spec}"
    ${PRINTF} '\\toprule\n'
    ${PRINTF} 'Benchmark & {\\normalfont{}Ops} & {\\normalfont{}Touched}'
    for ((i = 0; i < jvms; i++)); do
        if [ "$((i + 1))" -lt "${jvms}" ]; then
            ${PRINTF} ' & \\multicolumn{4}{c|}{%s}' "${labels[i]}"
        else
            ${PRINTF} ' & \\multicolumn{4}{c}{%s}' "${labels[i]}"
        fi
    done
    ${PRINTF} '\\\\\n'
    ${PRINTF} ' & &'
    for ((i = 0; i < jvms; i++)); do
        ${PRINTF} ' & {\\normalfont{}Cold} & \\(\\pm\\){\\normalfont{}95\\%%}'
        ${PRINTF} ' & {\\normalfont{}Warm} & \\(\\pm\\){\\normalfont{}95\\%%}'
    done
    ${PRINTF} '\\\\\n'
    ${PRINTF} '\\midrule\n'
    while IFS= read -r bench; do
        [ -z "${bench}" ] && continue
        ${PRINTF} '  \\texttt{%s}' "${bench}"
        base=$(stages bases-calls "${bench}")
        fused=$(stages hones-calls "${bench}")
        if [ -z "${base}" ] || [ -z "${fused}" ]; then
            echo "no operation count for ${bench}, so the table has no Ops cell to show for it" >&2
            exit 1
        fi
        ${PRINTF} ' & %s\\(\\to\\)%s & %s' "${base}" "${fused}" "$(touched "${bench}")"
        for ((i = 0; i < jvms; i++)); do
            ln=$(${GREP} "^${bench}," "csvs/${keys[i]}.csv" || true)
            cms=$(echo "${ln}" | cut -f6 -d,)
            chopt=$(echo "${ln}" | cut -f8 -d,)
            tms=$(echo "${ln}" | cut -f10 -d,)
            thopt=$(echo "${ln}" | cut -f12 -d,)
            clo=$(echo "${ln}" | cut -f16 -d,)
            chi=$(echo "${ln}" | cut -f17 -d,)
            wlo=$(echo "${ln}" | cut -f18 -d,)
            whi=$(echo "${ln}" | cut -f19 -d,)
            if [ "$((i + 1))" -lt "${jvms}" ]; then
                bar='|'
            else
                bar=''
            fi
            if [ -n "${tms}" ] && awk "BEGIN {exit !(${tms} > 0)}" \
                && [ -n "${cms}" ] && awk "BEGIN {exit !(${cms} > 0)}"; then
                cold=$(perl -E "say ${chopt} / ${cms}")
                warm=$(perl -E "say ${thopt} / ${tms}")
                ${PRINTF} ' & %s & %s & %s & %s' \
                    "$(ratio "${cold}")" "$(band "${cold}" "${clo}" "${chi}")" \
                    "$(ratio "${warm}")" "$(band "${warm}" "${wlo}" "${whi}")"
            else
                ${PRINTF} ' & \\multicolumn{4}{c%s}{\\texttt{n/a}}' "${bar}"
            fi
        done
        ${PRINTF} '\\\\\n'
    done <<< "${benches}"
    ${PRINTF} '\\bottomrule\n'
    ${PRINTF} '\\end{tabularx}\n'
) > "${tex}"
