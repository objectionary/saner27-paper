#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The scalar figures that tex/results.tex quotes from the benchmark table:
# ratio extremes, exceptional cells, and derived percentage gains, each
# written to its own small .tex file, so that the prose follows the data
# whenever the table is regenerated.

# shellcheck disable=SC1091
source ./ratios.sh

rows=$(ratios)

quote() {
    ${PRINTF} '%s\\endinput' "$2" > "$1.tex"
    echo "Quote $1: $2"
}

quote warm-least "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote warm-most "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && $3 <= 1 && (!n || $3 > m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
list=$(echo "${rows}" | awk -v f="$(fusible)" '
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
quote gain "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
quote rest-least "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote rest-most "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && (!n || $3 > m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote rest-peak "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && (!n || $3 > m) { m = $3; b = $1; j = $2; n = 1 }
    END { printf "\\ff{%s} on %s", b, j }')"
quote cold-gain "$(echo "${rows}" | awk '
    $1 == "stateless" && (!n || $4 < m) { m = $4; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
# The benchmarks the intervals convict of a cold slowdown, those whose cold
# interval stays above 1.0 on every JVM, and those that only look slower,
# where the point ratio exceeds 1.0 everywhere but an interval covers it:
stiff=$(echo "${rows}" | awk '
    { if (!($1 in m) || $8 < m[$1]) m[$1] = $8 }
    END { for (b in m) if (m[b] > 1) print b }' | sort)
some=$(echo "${rows}" | awk -v s="${stiff}" '
    BEGIN { split(s, q, "\n"); for (i in q) st[q[i]] = 1 }
    { if (!($1 in m) || $4 < m[$1]) m[$1] = $4 }
    END { for (b in m) if (m[b] > 1 && !st[b]) print b }' | sort)
names() {
    awk '
        { f[n++] = "\\ff{" $0 "}" }
        END {
            for (i = 0; i < n; i++) {
                if (i > 0) { printf (i == n - 1 ? " and " : ", ") }
                printf "%s", f[i]
            }
        }'
}
quote stiff "$(echo "${stiff}" | names)"
if [ -z "${some}" ]; then
    phrase='No other benchmark loses on every JVM.'
elif [ "$(echo "${some}" | ${GREP} -c .)" -eq 1 ]; then
    phrase="$(echo "${some}" | names) loses on some of them, and elsewhere its interval covers \\(1.0\\)."
else
    phrase="$(echo "${some}" | names) lose on some of them, and elsewhere their intervals cover \\(1.0\\)."
fi
quote stiff-some "${phrase}"
quote stiff-least "$(echo "${rows}" | awk -v s="${stiff}" '
    BEGIN { split(s, q, "\n"); for (i in q) st[q[i]] = 1 }
    st[$1] && (!n || $4 < m) { m = $4; n = 1 }
    END { printf "%.2f", m }')"
quote stiff-most "$(echo "${rows}" | awk -v s="${stiff}" '
    BEGIN { split(s, q, "\n"); for (i in q) st[q[i]] = 1 }
    st[$1] && (!n || $4 > m) { m = $4; n = 1 }
    END { printf "%.2f", m }')"
quote stiff-warm "$(echo "${rows}" | awk -v s="${stiff}
${some}" '
    BEGIN { split(s, q, "\n"); for (i in q) st[q[i]] = 1 }
    st[$1] && (!n || $3 > m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote peak "$(echo "${rows}" | awk '
    { if ($3 > m) m = $3; if ($4 > m) m = $4 }
    END { printf "%.2f", m }')"
quote tuned "$(tuned | tr ' ' '\n' | awk '
    { f[n++] = "\\ff{" $0 "}" }
    END {
        for (i = 0; i < n; i++) {
            if (i > 0) { printf (i == n - 1 ? ", and " : ", ") }
            printf "%s", f[i]
        }
    }')"
quote jit-least "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $5 < m) { m = $5; n = 1 }
    END { printf "%.2f", m }')"
quote jit-most "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $5 > m) { m = $5; n = 1 }
    END { printf "%.2f", m }')"
quote alloc-base "$(echo "${rows}" | awk -v j="$(labels | head -1)" '
    $1 == "stateless" && $2 == j { printf "%.1f", $6 / 1048576 }')"
quote alloc-hone "$(echo "${rows}" | awk -v j="$(labels | head -1)" '
    $1 == "stateless" && $2 == j { printf "%.1f", $7 / 1048576 }')"
quote alloc-cut "$(echo "${rows}" | awk -v j="$(labels | head -1)" '
    $1 == "stateless" && $2 == j {
        d = ($7 / $6 - 1) * 100
        if (d > -0.05 && d < 0.05) { d = 0 }
        printf "%+.1f\\%%", d
    }')"
quote alloc-worst "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && $6 > 0 && (!n || $7 / $6 > m) { m = $7 / $6; b = $1; j = $2; n = 1 }
    END { printf "\\ff{%s} on %s (%+.0f\\%%)", b, j, (m - 1) * 100 }')"
quote alloc-drift "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && $6 > 0 && (!n || $7 / $6 > m) { m = $7 / $6; b = $1; j = $2; n = 1 }
    END { printf "\\ff{%s} on %s (%+.0f\\%%)", b, j, (m - 1) * 100 }')"

quote band "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; lo = $10; hi = $11; n = 1 }
    END { printf "%.3f--%.3f", lo, hi }')"
quote band-widest "$(echo "${rows}" | awk '
    function wider(r, lo, hi) { return (hi - r) > (r - lo) ? hi - r : r - lo }
    { c = wider($4, $8, $9); w = wider($3, $10, $11)
      if (c > m) m = c
      if (w > m) m = w }
    END { printf "%.3f", m }')"

quote inline-base "$(failures bases-inlining)"
quote inline-hone "$(failures hones-inlining)"
quote inline-relay "$(relays hones-inlining)"
quote inline-all-base "$(declines bases-inlining)"
quote inline-all-hone "$(declines hones-inlining)"
quote splits-base "$(splits bases-inlining)"
quote splits-hone "$(splits hones-inlining)"

quote ops-base "$(stages bases-ops stateless)"
quote ops-hone "$(stages hones-ops stateless)"
quote cold-least "$(echo "${rows}" | awk '
    $1 == "stateless" && (!n || $4 > m) { m = $4; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
quote cold-share-least "$(echo "${rows}" | awk '
    $1 == "stateless" && $3 < 1 && $4 < 1 && (!n || (1 - $4) / (1 - $3) < m) {
        m = (1 - $4) / (1 - $3); n = 1
    }
    END { printf "%.0f\\%%", m * 100 }')"
quote cold-share-most "$(echo "${rows}" | awk '
    $1 == "stateless" && $3 < 1 && $4 < 1 && (!n || (1 - $4) / (1 - $3) > m) {
        m = (1 - $4) / (1 - $3); n = 1
    }
    END { printf "%.0f\\%%", m * 100 }')"
