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
        sopt=()
        hopt=()
        while IFS= read -r f; do
            ms+=("$(${GREP} -F "sabj25.Main.${bench}\"" "${f}" | cut -f5 -d,)")
        done < <(${FIND} bases -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            s=$( (${GREP} -F "sabj25.Main.${bench}\"" "${f}" || true) | cut -f5 -d,)
            if [ -n "${s}" ]; then
                sopt+=("${s}")
            fi
        done < <(${FIND} strms -name "*+${v}.csv" | sort)
        while IFS= read -r f; do
            hopt+=("$(${GREP} -F "sabj25.Main.${bench}\"" "${f}" | cut -f5 -d,)")
        done < <(${FIND} hones -name "*+${v}.csv" | sort)
        if [ "${#sopt[@]}" -eq 0 ]; then
            savg=0
            srsd=0
        else
            savg=$(average "${sopt[@]}")
            srsd=$(rsd "${sopt[@]}")
        fi
        ${PRINTF} '%s,%f,%f,%f,%f,%f,%f\n' "${bench}" \
            "$(average "${ms[@]}")" "$(rsd "${ms[@]}")" \
            "${savg}" "${srsd}" \
            "$(average "${hopt[@]}")" "$(rsd "${hopt[@]}")"
    done <<< "${benches}"
) > "${csv}"
