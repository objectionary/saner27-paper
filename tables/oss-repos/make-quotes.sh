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

quote() {
    ${PRINTF} '%s\\endinput' "$2" > "$1.tex"
    echo "Quote $1: $2"
}

# @todo #104:45min Check the answer this section gives against these counts.
#  "tex/results.tex" still opens its summary with "yes for correctness", which
#  is a claim no script verifies, whereas the sabj25 table has
#  "check-claims.sh" to stop the build when the narrative outruns the data.
#  An equivalent here should fail when "passed" falls below "attempted", so
#  that a regression cannot be answered "yes" by a stale sentence.
# The correctness half of RQ2 is a whole clause rather than a number, so the
# prose cannot claim a cleaner outcome than the runs produced. "Attempted"
# counts only the runs whose suite was green before fusion, since a repository
# that was already red says nothing about the rewrite.
read -r attempted passed hfails < <(${FIND} csvs -name '*.csv' -exec cat {} + \
    | awk -F, '{ a += $14; p += $15; h += $16 } END { printf "%d %d %d\n", a, p, h }')
if [ "${attempted}" -eq 0 ]; then
    echo "no repository had a suite that passed before fusion, so the text cannot say what fusion did to it" >&2
    exit 1
fi

# The counts are plural only once they exceed one, and the smoke build leaves
# every knob at one, so each noun is agreed against the number beside it.
runs="suite $(noun "${attempted}" run runs)"
if [ "${passed}" -eq "${attempted}" ]; then
    phrase="Every one of the \\(${attempted}\\) ${runs} that passed before fusion passed after it"
else
    phrase="\\($(( attempted - passed ))\\) of the \\(${attempted}\\) ${runs} that passed before fusion failed after it"
fi
if [ "${hfails}" -gt 0 ]; then
    phrase="${phrase}, and the rewrite itself failed in \\(${hfails}\\) $(noun "${hfails}" module modules), which were measured unfused"
fi
quote verdict "${phrase}."

rows=$(${FIND} csvs -name '*.csv' -exec cat {} + \
    | awk -F, '$6 > 0 && $10 > 0 && $13 > 0 { printf "%s %f %f\n", $1, $10, $13 }')
if [ -z "${rows}" ]; then
    echo "no repository in csvs/ was both built and timed compiling, so there is nothing to quote" >&2
    exit 1
fi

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
