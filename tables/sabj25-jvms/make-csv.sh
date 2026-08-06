#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

# shellcheck disable=SC1091
source ../functions.sh

v=$(basename "${csv}")
v=${v%.*}

mkdir -p "$(dirname "${csv}")"

first=$(${FIND} bases -name "*+${v}.csv" | sort | head -1)
benches=$(${GREP} -F 'sabj25.Main.' "${first}" | cut -f1 -d, | tr -d '"' | ${SED} 's/^sabj25.Main.//' | sort -u)

(
    while IFS= read -r bench; do
        ms=()
        hopt=()
        cms=()
        chopt=()
        while IFS= read -r f; do
            ms+=("$(${GREP} -F "sabj25.Main.${bench}\"" "${f}" | cut -f5 -d,)")
        done < <(${FIND} bases -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            hopt+=("$(${GREP} -F "sabj25.Main.${bench}\"" "${f}" | cut -f5 -d,)")
        done < <(${FIND} hones -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            cms+=("$(${GREP} -F "sabj25.Main.${bench}\"" "${f}" | cut -f5 -d,)")
        done < <(${FIND} bases-cold -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            chopt+=("$(${GREP} -F "sabj25.Main.${bench}\"" "${f}" | cut -f5 -d,)")
        done < <(${FIND} hones-cold -name "*+${v}.csv" | sort)
        ${PRINTF} '%s,%f,%f,%f,%f,%f,%f,%f,%f\n' "${bench}" \
            "$(average "${ms[@]}")" "$(rsd "${ms[@]}")" \
            "$(average "${hopt[@]}")" "$(rsd "${hopt[@]}")" \
            "$(average "${cms[@]}")" "$(rsd "${cms[@]}")" \
            "$(average "${chopt[@]}")" "$(rsd "${chopt[@]}")"
    done <<< "${benches}"
) > "${csv}"
