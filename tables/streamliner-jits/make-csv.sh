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
        if grep -q "${plain}" "${f}"; then
            echo "${method},true" >> "${b}"
        else
            echo "${method},false" >> "benches/${v}/${method}.csv"
        fi
        optimised="org.eolang.hone.jmh.${class}Opt::${method}"
        b="benches/${v}/${method}.opt.csv"
        if grep -q "${optimised}" "${f}"; then
            echo "${method},true" >> "${b}"
        else
            echo "${method},false" >> "${b}"
        fi
    done < <(find . -name "*+${v}.out")
done

(
    while IFS= read -r f; do
        opt=()
        bench=$(basename "${f}" | sed 's/\.csv//g')
        while IFS=',' read -r _ o; do
            opt+=("${o}")
        done < "${f}"
        printf '%s,%s,%s\n' "${bench//\.opt/}" "$(if [[ "${bench}" =~ ^.*\.opt$ ]]; then printf 'after'; else printf 'before'; fi)" "${opt[@]}"
    done < <(find "benches/${v}" -name '*.csv')
) > "${csv}"
