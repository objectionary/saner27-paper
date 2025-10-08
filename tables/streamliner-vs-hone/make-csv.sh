#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

# shellcheck disable=SC1091
source ../functions.sh

if [ "$csv" == 'before.csv' ]; then
    v=${JVM_BEFORE}
else
    v=${JVM_AFTER}
fi

rm -rf "benches/${v}"
mkdir -p "benches/${v}"

while IFS= read -r f; do
    n=$(basename "${f}" | sed 's/.out//g')
    while IFS= read -r ln; do
        bench=$(echo "${ln}" | cut -f6 -d. | cut -f1 -d'"')
        ms=$(echo "${ln}" | cut -f5 -d,)
        opt=$(grep "TestStreamOpt.${bench}\"" "${n}.out" | cut -f5 -d,)
        hopt=$(grep "TestStreamOpt.${bench}\"" "${n}.hone" | cut -f5 -d,)
        printf '%s,%s,%s\n' "${ms}" "${opt}" "${hopt}" >> "benches/${v}/${bench}.csv"
    done < <(grep -v Benchmark "${f}" | grep -v TestStreamOpt)
done < <(find . -name "*+${v}.out")

(
    while IFS= read -r f; do
        ms=()
        opt=()
        hopt=()
        bench=$(basename "${f}" | sed 's/.csv//g')
        while IFS= read -r ln; do
            readarray -t ms < <(echo "${ln}" | cut -f1 -d,)
            readarray -t opt < <(echo "${ln}" | cut -f2 -d,)
            readarray -t hopt < <(echo "${ln}" | cut -f3 -d,)
        done < <(cat "${f}")
        printf '%s,%f,%f,%f,%f,%f,%f\n' "${bench}" \
            "$(average "${ms[@]}")" "$(rsd "${ms[@]}")" \
            "$(average "${opt[@]}")" "$(rsd "${opt[@]}")" \
            "$(average "${hopt[@]}")" "$(rsd "${hopt[@]}")"
    done < <(find "benches/${v}" -name '*.csv' | sort)
) > "${csv}"
