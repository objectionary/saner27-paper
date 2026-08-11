#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# How many libraries of the corpus come from its hand-picked stratum, the one
# chosen for its stream-intensive code rather than for its popularity, so the
# paper can say how the sampling frame is split.

tex=$1

# shellcheck disable=SC1091
source ../functions.sh

seeded=$(${GREP} -c '[^[:space:]]' seeds.txt)
if [ "${seeded}" -gt "${CORPUS}" ]; then
    seeded=${CORPUS}
fi
${PRINTF} '%s\\endinput' "$(numeral "${seeded}")" > "${tex}"
