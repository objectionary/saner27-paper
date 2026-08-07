#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The share of all intermediate stream operations in the corpus that are
# sink-free, which is the fragment of the stream API that Hone fuses.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh
# shellcheck disable=SC1091
source ./totals.sh

read -r intops sinkfree _ < <(totals)
${PRINTF} '%s\\endinput' "$(share "${sinkfree}" "${intops}")" > "${tex}"
