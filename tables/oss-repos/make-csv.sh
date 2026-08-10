#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

# shellcheck disable=SC1091
source ../functions.sh

slug=$(basename "${csv}")
slug=${slug%.*}

mkdir -p "$(dirname "${csv}")"

runs=()
while IFS= read -r f; do
    runs+=("${f}")
done < <(${FIND} runs -name "*+${slug}.csv" | sort)
first=${runs[0]}
IFS=, read -r repo _ loc classes streams edits _ _ _ _ _ opsbefore opsafter _ < "${first}"

befores=()
afters=()
hones=()
compiles=()
for f in "${runs[@]}"; do
    IFS=, read -r _ _ _ _ _ _ b h a _ ao _ _ c < "${f}"
    if [ -z "${c}" ]; then
        echo "no compile time in ${f}, this data predates the current harness and must be re-measured" >&2
        exit 1
    fi
    if [ "${ao}" = "pass" ]; then
        befores+=("${b}")
        afters+=("${a}")
        hones+=("${h}")
        compiles+=("${c}")
    fi
done

if [ "${#befores[@]}" -eq 0 ]; then
    ${PRINTF} '%s,%s,%s,%s,%s,0,0,0,0,0,%s,%s,0\n' \
        "${repo}" "${loc}" "${classes}" "${streams}" "${edits}" \
        "${opsbefore}" "${opsafter}" > "${csv}"
else
    ${PRINTF} '%s,%s,%s,%s,%s,%f,%f,%f,%f,%f,%s,%s,%f\n' \
        "${repo}" "${loc}" "${classes}" "${streams}" "${edits}" \
        "$(average "${befores[@]}")" "$(rsd "${befores[@]}")" \
        "$(average "${afters[@]}")" "$(rsd "${afters[@]}")" \
        "$(average "${hones[@]}")" "${opsbefore}" "${opsafter}" \
        "$(average "${compiles[@]}")" > "${csv}"
fi
