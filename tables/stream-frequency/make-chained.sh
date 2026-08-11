#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# How many libraries of the corpus hold at least one fusible chain, which is
# the sparsest fact of the frequency study and the one that decides whether
# fusion is motivated by ubiquity or by the pipelines that run hot.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh
# shellcheck disable=SC1091
source ./totals.sh

n=0
while read -r chain _; do
    [ "${chain}" -gt 0 ] && n=$((n + 1))
done < <(clusters)
${PRINTF} '%s\\endinput' "$(numeral "${n}")" > "${tex}"
