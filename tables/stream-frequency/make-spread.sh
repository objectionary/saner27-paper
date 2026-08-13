#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The 95% confidence interval of the share of fusible chains that only the
# sink-free extension can fuse, bootstrapped over the libraries of the corpus
# rather than over the chains, since a library is the unit the corpus samples.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh
# shellcheck disable=SC1091
source ./totals.sh

chains=()
exts=()
while read -r chain ext; do
    chains+=("${chain}")
    exts+=("${ext}")
done < <(clusters)
# A corpus small enough to hold no fusible chain at all leaves the bootstrap
# nothing to resample, which a one-library CORPUS reaches easily:
if [ "$(perl -E 'say eval join "+", @ARGV, 0' "${chains[@]}")" -eq 0 ]; then
    ${PRINTF} '\\tbd{n/a}\\endinput' > "${tex}"
    exit 0
fi
read -r low high < <(clustered "${exts[*]}" "${chains[*]}")
${PRINTF} '%s--%s\\endinput' \
    "$(per "$(perl -E "say ${low} * 100")" 0)" \
    "$(per "$(perl -E "say ${high} * 100")" 0)" > "${tex}"
