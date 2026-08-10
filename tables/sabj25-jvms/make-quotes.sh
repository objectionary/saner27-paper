#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The scalar figures that tex/results.tex quotes from the benchmark table:
# ratio extremes, exceptional cells, and derived percentage gains, each
# written to its own small .tex file, so that the prose follows the data
# whenever the table is regenerated.

# The benchmarks whose pipelines consist mostly of fusible per-item
# operations, as classified in the results section of the paper.
fusible='fold overhead sources stateless'

keys=()
labels=()
while IFS= read -r ln; do
    [ -z "${ln}" ] && continue
    keys+=("$(echo "${ln}" | awk '{print $4 "-" $2}')")
    labels+=("$(echo "${ln}" | awk '{print $1}')")
done < <(head -"${VENDORS:-1}" jvms.txt)

rows=$(
    for ((i = 0; i < ${#keys[@]}; i++)); do
        while IFS=, read -r bench ms _ hopt _ cms _ chopt _; do
            awk -v bench="${bench}" -v jvm="${labels[i]}" \
                -v warm="${hopt}" -v wbase="${ms}" \
                -v cold="${chopt}" -v cbase="${cms}" \
                'BEGIN {
                    if (wbase > 0 && cbase > 0) {
                        printf "%s %s %.6f %.6f\n", bench, jvm, warm / wbase, cold / cbase
                    }
                }'
        done < "csvs/${keys[i]}.csv"
    done
)

quote() {
    ${PRINTF} '%s\\endinput' "$2" > "$1.tex"
    echo "Quote $1: $2"
}

quote warm-least "$(echo "${rows}" | awk -v f="${fusible}" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote warm-most "$(echo "${rows}" | awk -v f="${fusible}" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && $3 <= 1 && (!n || $3 > m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
list=$(echo "${rows}" | awk -v f="${fusible}" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && $3 > 1 { printf "\\ff{%s} on %s (%.2f)\n", $1, $2, $3 }')
if [ -z "${list}" ]; then
    phrase='with no exceptions'
elif [ "$(echo "${list}" | ${GREP} -c .)" -eq 1 ]; then
    phrase="the single exception being ${list}"
else
    phrase="the exceptions being $(echo "${list}" | awk 'NR > 1 { printf ", " } { printf "%s", $0 }')"
fi
quote warm-exceptions "${phrase}"
quote gain "$(echo "${rows}" | awk -v f="${fusible}" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
quote rest-least "$(echo "${rows}" | awk -v f="${fusible}" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote rest-most "$(echo "${rows}" | awk -v f="${fusible}" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && (!n || $3 > m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote rest-peak "$(echo "${rows}" | awk -v f="${fusible}" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && (!n || $3 > m) { m = $3; b = $1; j = $2; n = 1 }
    END { printf "\\ff{%s} on %s", b, j }')"
quote cold-gain "$(echo "${rows}" | awk '
    $1 == "stateless" && (!n || $4 < m) { m = $4; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
quote ordered-least "$(echo "${rows}" | awk '
    $1 == "ordered" && (!n || $4 < m) { m = $4; n = 1 }
    END { printf "%.2f", m }')"
quote ordered-most "$(echo "${rows}" | awk '
    $1 == "ordered" && (!n || $4 > m) { m = $4; n = 1 }
    END { printf "%.2f", m }')"
quote peak "$(echo "${rows}" | awk '
    { if ($3 > m) m = $3; if ($4 > m) m = $4 }
    END { printf "%.2f", m }')"
