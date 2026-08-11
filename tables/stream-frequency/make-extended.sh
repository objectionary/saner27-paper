#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# How many libraries of the corpus hold a chain that only the sink-free
# extension can fuse. Half of the libraries holding any chain hold none of
# these, so the pooled share hides how unevenly the extension pays off.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh
# shellcheck disable=SC1091
source ./totals.sh

n=0
while read -r chain ext; do
    if [ "${chain}" -gt 0 ] && [ "${ext}" -gt 0 ]; then
        n=$((n + 1))
    fi
done < <(clusters)
${PRINTF} '%s\\endinput' "$(numeral "${n}")" > "${tex}"
