#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

# shellcheck disable=SC1091
source ../functions.sh

v=$(basename "${csv}")
v=${v//.csv/}

rm -rf "benches/${v}"
mkdir -p "benches/${v}"

while IFS= read -r f; do
    name="filterCount"
    plain="org.eolang.hone.jmh.TestFilterCount::${name}"
    optimised="org.eolang.hone.jmh.TestFilterCountOpt::${name}"
    grep -q ${plain} ${f} && echo "${name},true" >> benches/${v}/${name}.csv || echo "filterCount,false" >> benches/${v}/${name}.csv 
    grep -q ${optimised} ${f} && echo "${name},true" >> benches/${v}/${name}.opt.csv || echo "filterCount,false" >> benches/${v}/${name}.opt.csv 
done < <(find . -name "*+${v}.out")

(
    while IFS= read -r f; do
        opt=()
        bench=$(basename "${f}" | sed 's/.csv//g')
        while IFS=',' read -r m o; do
            opt+=("${o}")
        done < "${f}"
        printf '%s,%s,%s\n' "${bench}" "${opt}"
    done < <(find "benches/${v}" -name '*.csv')
) > "${csv}"
