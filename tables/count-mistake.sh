#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1
root=${2:-tables/}

mistakes=()
while IFS= read -r csv; do
    while IFS= read -r ln; do
        m=$(echo "${ln}" | cut -f6 -d',')
        if [[ "${m}" =~ ^[0-9]\.[0-9]+$ ]]; then
            mistakes+=("${m}")
        fi
    done < <(cat "${csv}")
done < <(find "${root}" -path '*/bases/*.csv' -o -path '*/hones/*.csv' -o -name '*.out' -o -name '*.hone')

max=$(printf '%s\n' "${mistakes[@]}" | awk 'NR==1 || $1 > max { max=$1 } END{ print max }')
if [ -z "${max}" ]; then
    max=0
fi

${PRINTF:-printf} '%0.3f\\endinput' "${max}" > "${tex}"

echo "Found ${#mistakes[@]} mistakes, maximum is ${max}"
