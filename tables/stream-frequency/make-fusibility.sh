#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The share of fusible chains in the corpus that hold no adjacent map/filter
# pair and therefore become optimizable only through the sink-free extension.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh
# shellcheck disable=SC1091
source ./totals.sh

read -r _ _ _ chains _ ext < <(totals)
${PRINTF} '%s\\endinput' "$(share "${ext}" "${chains}")" > "${tex}"
