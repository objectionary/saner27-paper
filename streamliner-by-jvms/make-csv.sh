#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) Yegor Bugayenko, 2025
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
    while IFS= read -r ln; do
        bench=$(echo "${ln}" | cut -f6 -d. | cut -f1 -d'"')
        ms=$(echo "${ln}" | cut -f5 -d,)
        opt=$(grep "TestStreamOpt.${bench}\"" "${f}" | cut -f5 -d,)
        printf "%s,%s\n" "${ms}" "${opt}" >> "benches/${v}/${bench}.csv"
    done < <(grep -v Benchmark "${f}" | grep -v TestStreamOpt)
done < <(find . -name "*+${v}.out")

(
    while IFS= read -r f; do
        ms=()
        opt=()
        bench=$(basename "${f}" | sed 's/.csv//g')
        while IFS= read -r ln; do
            readarray -t ms < <(echo "${ln}" | cut -f1 -d,)
            readarray -t opt < <(echo "${ln}" | cut -f2 -d,)
        done < <(cat "${f}")
        printf '%s,%f,%f,%f,%f\n' "${bench}" \
            "$(average "${ms[@]}")" "$(rsd "${ms[@]}")" \
            "$(average "${opt[@]}")" "$(rsd "${opt[@]}")"
    done < <(find "benches/${v}" -name '*.csv')
) > "${csv}"
