#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

# shellcheck disable=SC1091
source ../functions.sh

v=$(basename "${csv}")
v=${v//\.csv/}

rm -rf "benches/${v}"
mkdir -p "benches/${v}"

for n in TestFilterCount.filterCount TestFilterMapCount.filterMapCount; do
    class=$(echo "${n}" | cut -f1 -d'.')
    method=$(echo "${n}" | cut -f2 -d'.')
    while IFS= read -r f; do
        plain="org.eolang.hone.jmh.${class}::${method}"
        b="benches/${v}/${method}.csv"
        if ${GREP} -F -q "${plain}" "${f}"; then
            echo "${method},true" >> "${b}"
        else
            echo "${method},false" >> "${b}"
        fi
        optimised="org.eolang.hone.jmh.${class}Opt::${method}"
        b="benches/${v}/${method}.opt.csv"
        if ${GREP} -F -q "${optimised}" "${f}"; then
            echo "${method},true" >> "${b}"
        else
            echo "${method},false" >> "${b}"
        fi
    done < <(${FIND} . -name "*+${v}.out")
done

(
    while IFS= read -r f; do
        opt=()
        bench=$(basename "${f}" | ${SED} 's/\.csv//g')
        while IFS=',' read -r _ o; do
            opt+=("${o}")
        done < "${f}"
        for value in "${opt[@]}"; do
            if [[ "$value" != "true" && "$value" != "false" ]]; then
                echo "ERROR: Invalid boolean value '$value' in file $f" >&2
                exit 1
            fi
        done
        # There might be multiple entries
        # Like:
        # filterCount,true
        # filterCount,false
        # Thus, we need to determine the overall result
        # Apply AND operation to all boolean values
        result="true"
        for value in "${opt[@]}"; do
            if [[ "$value" == "false" ]]; then
                result="false"
                break
            fi
        done
        ${PRINTF} '%s,%s,%s\n' "${bench//\.opt/}" "$(if [[ "${bench}" =~ ^.*\.opt$ ]]; then ${PRINTF} 'after'; else ${PRINTF} 'before'; fi)" "${result}"
    done < <(${FIND} "benches/${v}" -name '*.csv')
) > "${csv}"
