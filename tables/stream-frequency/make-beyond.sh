#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The share of sink-free operations in the corpus that are neither map nor
# filter, which is what the sink-free extension adds to previous fusion.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh
# shellcheck disable=SC1091
source ./totals.sh

read -r _ sinkfree beyond _ < <(totals)
${PRINTF} '%s\\endinput' "$(share "${beyond}" "${sinkfree}")" > "${tex}"
