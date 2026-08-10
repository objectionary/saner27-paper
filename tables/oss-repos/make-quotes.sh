#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The scalar figures that tex/results.tex quotes from the repository table:
# what the rewrite costs in seconds, and what share of a build that carries
# it the rewrite takes, each written to its own small .tex file, so that the
# prose follows the data whenever the table is regenerated.

# shellcheck disable=SC1091
source ../functions.sh

rows=$(${FIND} csvs -name '*.csv' -exec cat {} + \
    | awk -F, '$6 > 0 && $10 > 0 && $13 > 0 { printf "%s %f %f\n", $1, $10, $13 }')
if [ -z "${rows}" ]; then
    echo "no repository in csvs/ was both built and timed compiling, so there is nothing to quote" >&2
    exit 1
fi

quote() {
    ${PRINTF} '%s\\endinput' "$2" > "$1.tex"
    echo "Quote $1: $2"
}

quote hone-least "$(echo "${rows}" | awk '
    (!n || $2 < m) { m = $2; n = 1 }
    END { printf "%.0f", m }')"
quote hone-most "$(echo "${rows}" | awk '
    (!n || $2 > m) { m = $2; n = 1 }
    END { printf "%.0f", m }')"
quote share-least "$(echo "${rows}" | awk '
    { s = $2 / ($2 + $3) * 100; if (!n || s < m) { m = s; n = 1 } }
    END { printf "%.0f\\%%", m }')"
quote share-most "$(echo "${rows}" | awk '
    { s = $2 / ($2 + $3) * 100; if (!n || s > m) { m = s; n = 1 } }
    END { printf "%.0f\\%%", m }')"
