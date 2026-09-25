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

# The space-separated items of the second argument as an English list, each
# wrapped in the TeX command the first argument names, or in nothing when it
# is empty.
series() {
    echo "$2" | tr ' ' '\n' | awk -v cmd="$1" '
        NF { f[n++] = (cmd == "" ? $0 : "\\" cmd "{" $0 "}") }
        END {
            for (i = 0; i < n; i++) {
                if (i > 0) { printf (i == n - 1 ? (n == 2 ? " and " : ", and ") : ", ") }
                printf "%s", f[i]
            }
        }'
}

# How a count moved from the first argument to the second, as the verb and
# its two numbers, for a plural subject in the prose: "fall from 37 to 22",
# "rise from 62 to 101", or "stay at 26". The verb is read off the numbers,
# since a verb written into the prose keeps saying "fall" after a run in
# which the count rose.
trend() {
    if [ "$2" -lt "$1" ]; then
        ${PRINTF} 'fall from %s to %s' "$1" "$2"
    elif [ "$2" -gt "$1" ]; then
        ${PRINTF} 'rise from %s to %s' "$1" "$2"
    else
        ${PRINTF} 'stay at %s' "$1"
    fi
}

# The tuned flags of every JVM under test, grouped by the list they share and
# followed by the JVMs it was used on. The vendors do not share one list,
# since the C2 inlining budgets reach no compiler but C2, and reading the
# groups off jvms.txt keeps the footnote true to whichever columns VENDORS
# leaves in the table rather than naming a JVM the run never measured.
flags() {
    local sets=() names=() label key list found i
    while read -r label key; do
        list=$(tuned "${key}")
        found=-1
        for ((i = 0; i < ${#sets[@]}; i++)); do
            if [ "${sets[i]}" = "${list}" ]; then
                found=${i}
            fi
        done
        if [ "${found}" -lt 0 ]; then
            sets+=("${list}")
            names+=("${label}")
        else
            names[found]="${names[found]} ${label}"
        fi
    done < <(head -"${VENDORS:-1}" jvms.txt | awk 'NF {print $1, $4 "-" $2}')
    for ((i = 0; i < ${#sets[@]}; i++)); do
        if [ "${i}" -gt 0 ]; then
            ${PRINTF} '; '
        fi
        ${PRINTF} '%s on %s' "$(series ff "${sets[i]}")" "$(series '' "${names[i]}")"
    done
}

# What the set of JVMs under test spans, which is fewer optimizers than it
# looks: the prose reports how many JVMs ran the benchmarks, and a reader who
# counts that many compilers is wrong whenever two builds top out in the same
# one. Grouped off jvms.txt, like the flag footnote, so the clause follows
# whichever columns VENDORS leaves in the table rather than naming a JVM the
# run never measured, and it claims fewer compilers than columns only when
# there really are fewer.
span() {
    local seen=() key name found i total=0
    while read -r key; do
        name=$(compiler "${key}")
        found=-1
        for ((i = 0; i < ${#seen[@]}; i++)); do
            if [ "${seen[i]}" = "${name}" ]; then
                found=${i}
            fi
        done
        if [ "${found}" -lt 0 ]; then
            seen+=("${name}")
        fi
        total=$((total + 1))
    done < <(keys)
    if [ "${total}" -eq 1 ]; then
        ${PRINTF} 'which reaches its steady state through %s' "${seen[0]}"
    elif [ "${#seen[@]}" -eq 1 ]; then
        ${PRINTF} 'all reaching their steady state through the same %s, so the columns vary the packaging and not the compiler' "${seen[0]}"
    elif [ "${#seen[@]}" -eq "${total}" ]; then
        ${PRINTF} 'reaching their steady state through %s' "$(series '' "${seen[*]}")"
    else
        ${PRINTF} 'reaching their steady state through %s, so the columns span %s compilers and not %s' \
            "$(series '' "${seen[*]}")" "$(numeral "${#seen[@]}")" "$(numeral "${total}")"
    fi
}

quote span "$(span)"

# The benchmarks every ratio below is taken over, with their count, both read
# off the operation counts by "fusible", so the prose cannot name a set the
# data does not produce:
shortened=$(fusible | wc -w | tr -d ' ')
noun=benchmarks
[ "${shortened}" -ne 1 ] || noun=benchmark
quote fusible "$(numeral "${shortened}") ${noun}: $(series ff "$(fusible)")"
# The benchmarks Hone rewrote without shortening, which are neither among
# those above nor among the untouched ones the ratios further down range
# over, since their operations were traded one for one:
quote lifted "$(series ff "$(lifted)")"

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
    phrase="the exceptions being $(echo "${list}" | awk '{ f[n++] = $0 } END { for (i = 0; i < n; i++) { if (i > 0) { printf (i == n - 1 ? (n == 2 ? " and " : ", and ") : ", ") } printf "%s", f[i] } }')"
fi
quote warm-exceptions "${phrase}"
quote gain "$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
quote rest-least "$(echo "${rows}" | awk -v f="$(untouched)" '
    BEGIN { split(f, q, " "); for (i in q) un[q[i]] = 1 }
    un[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote rest-most "$(echo "${rows}" | awk -v f="$(untouched)" '
    BEGIN { split(f, q, " "); for (i in q) un[q[i]] = 1 }
    un[$1] && (!n || $3 > m) { m = $3; n = 1 }
    END { printf "%.2f", m }')"
quote rest-peak "$(echo "${rows}" | awk -v f="$(untouched)" '
    BEGIN { split(f, q, " "); for (i in q) un[q[i]] = 1 }
    un[$1] && (!n || $3 > m) { m = $3; b = $1; j = $2; n = 1 }
    END { printf "\\ff{%s} on %s", b, j }')"
# How many of those cells rise above 1.1, and out of how many. The count moves
# with the machine, so the prose quotes it instead of naming one cell and
# calling it alone:
loud=$(echo "${rows}" | awk -v f="$(untouched)" '
    BEGIN { split(f, q, " "); for (i in q) un[q[i]] = 1 }
    un[$1] && $3 > 1.1 { n++ }
    END { print n + 0 }')
cells=$(echo "${rows}" | awk -v f="$(untouched)" '
    BEGIN { split(f, q, " "); for (i in q) un[q[i]] = 1 }
    un[$1] { n++ }
    END { print n + 0 }')
if [ "${loud}" -eq 0 ]; then
    phrase='No cell there rises above \(1.1\).'
elif [ "${loud}" -eq 1 ]; then
    phrase="Of the ${cells} cells there, one rises above \\(1.1\\)."
else
    phrase="Of the ${cells} cells there, $(numeral "${loud}") rise above \\(1.1\\)."
fi
quote rest-verdict "${phrase}"
# The benchmark named after the operations this paper extends fusion to. Its
# row is quoted whichever way it comes out, since a contribution whose own
# benchmark goes unreported invites the doubt the number settles. Both halves
# are rendered rather than written, because the operation count moves with the
# rule set and the ratio with the machine.
plain=$(stages bases-calls stateful)
fused=$(stages hones-calls stateful)
if [ "${plain}" = "${fused}" ]; then
    phrase="Fusion removes none of its ${plain} operations"
else
    phrase="Fusion takes it from ${plain} operations to ${fused}"
fi
span=$(echo "${rows}" | awk '
    $1 == "stateful" {
        if (n == 0 || $3 < least) { least = $3 }
        if (n == 0 || $3 > most) { most = $3 }
        n++
    }
    END { printf "%.2f %.2f", least, most }')
if [ "${span% *}" = "${span#* }" ]; then
    phrase="${phrase}, and its warm ratio is \\(${span% *}\\)."
else
    phrase="${phrase}, and its warm ratios span \\(${span% *}\\) to \\(${span#* }\\)."
fi
quote stateful-verdict "${phrase}"
quote cold-gain "$(echo "${rows}" | awk '
    $1 == "stateless" && (!n || $4 < m) { m = $4; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
# The interpreted regime, where "-Xint" keeps every compiler out of the
# measurement, so a gain here is work the item's path no longer performs.
# The cold regime cannot carry that claim, since a single shot over a
# million items still reaches C2 and swaps the driving loop on-stack.
# A zero in that column means "never measured", and a percentage rendered
# from it would be one the run never produced:
interpreted=$(echo "${rows}" | awk '$1 == "stateless" && $12 > 0')
if [ -z "${interpreted}" ]; then
    echo "No interpreted measurement for stateless, so the gain that rules the compiler out cannot be quoted"
    exit 1
fi
quote int-gain "$(echo "${interpreted}" | awk '
    (!n || $12 < m) { m = $12; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
quote int-least "$(echo "${interpreted}" | awk '
    (!n || $12 > m) { m = $12; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"
quote int-share-least "$(echo "${interpreted}" | awk '
    $3 < 1 && (!n || (1 - $12) / (1 - $3) < m) { m = (1 - $12) / (1 - $3); n = 1 }
    END { printf "%.0f\\%%", m * 100 }')"
quote int-share-most "$(echo "${interpreted}" | awk '
    $3 < 1 && (!n || (1 - $12) / (1 - $3) > m) { m = (1 - $12) / (1 - $3); n = 1 }
    END { printf "%.0f\\%%", m * 100 }')"

# Which mechanism the prose may credit is a question the run answers, not
# the author: the interpreted gain is work the item's path no longer
# performs, and whatever is left over appears only once the compiler runs.
# So the sentence is rendered from the weakest share the table holds,
# and the paper cannot claim a mechanism the measurement does not show:
share=$(echo "${interpreted}" | awk '
    $3 < 1 && (!n || (1 - $12) / (1 - $3) < m) { m = (1 - $12) / (1 - $3); n = 1 }
    END { printf "%.3f", m }')
if awk -v s="${share}" 'BEGIN { exit !(s >= 0.5) }'; then
    phrase="Most of the gain is thus work that the item's path no longer performs,
  rather than a decision the compiler took because of fusion."
else
    phrase="Most of the gain therefore arrives only once the compiler runs,
  so fusion earns it by handing the compiler a better shape,
  not by removing work from the item's path."
fi
quote int-verdict "${phrase}"
quote int-share-most "$(echo "${rows}" | awk '
    $1 == "stateless" && $12 > 0 && $3 < 1 && (!n || (1 - $12) / (1 - $3) > m) \
        { m = (1 - $12) / (1 - $3); n = 1 }
    END { printf "%.0f\\%%", m * 100 }')"
# The one benchmark that loses most when cold, which is the only cell the
# prose discusses there. Which benchmark that is changes from run to run, so
# the text names none of them and quotes these instead: the cell itself, what
# its intervals say across the JVMs, how many operations it constructs before
# and after fusion, and what it still loses once the compiler has seen it:
read -r chilled onjvm < <(echo "${rows}" | awk '
    (!n || $4 > m) { m = $4; b = $1; j = $2; n = 1 }
    END { print b, j }')
quote worst "$(echo "${rows}" | awk -v b="${chilled}" -v j="${onjvm}" '
    $1 == b && $2 == j { printf "\\ff{%s} on %s (%.2f)", b, j, $4 }')"
quote worst-warm "$(echo "${rows}" | awk -v b="${chilled}" -v j="${onjvm}" '
    $1 == b && $2 == j { printf "%.2f", $3 }')"
above=$(echo "${rows}" | awk -v b="${chilled}" '$1 == b && $8 > 1 { n++ } END { print n + 0 }')
vms=$(echo "${rows}" | awk -v b="${chilled}" '$1 == b { n++ } END { print n + 0 }')
if [ "${above}" -eq 0 ]; then
    phrase='No interval separates it from \(1.0\) on any JVM.'
elif [ "${above}" -eq "${vms}" ]; then
    phrase='Its interval stays above \(1.0\) on every JVM.'
else
    phrase="Its interval stays above \\(1.0\\) on $(numeral "${above}") of the $(numeral "${vms}") JVMs, and covers it elsewhere."
fi
quote worst-verdict "${phrase}"
quote worst-ops-base "$(stages bases-calls "${chilled}")"
quote worst-ops-hone "$(stages hones-calls "${chilled}")"
quote peak "$(echo "${rows}" | awk '
    { if ($3 > m) m = $3; if ($4 > m) m = $4 }
    END { printf "%.2f", m }')"
quote tuned "$(flags)"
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

# The spread JMH measures inside one run, which the bootstrap interval beside
# every ratio leaves out, so the caption states its size instead of only
# naming it. Taken as the widest of the errors JMH reported for the rows the
# Warm column is built from, since that is the column the claim rests on and
# what a caveat needs is a bound. The clause names the regime rather than
# quietly standing for both, because the cold one times a single invocation
# per fork and the error JMH prints there sizes the distance between forks,
# not the distance the interval omits. A zero means every run left JMH too
# few samples to estimate an error at all, which the knobs decide, so the
# clause says that rather than quoting a spread nothing measured:
jerr=$(echo "${rows}" | awk '{ if ($15 > m) m = $15 } END { printf "%.6f", m }')
if awk -v j="${jerr}" 'BEGIN { exit !(j > 0) }'; then
    phrase="Measured as the \\(99.9\\%\\) error JMH reports, it reaches $(per "$(perl -E "say ${jerr} * 100")" 0) of the score at its widest when warm."
else
    phrase='These knobs leave JMH too few samples per run to measure it at all.'
fi
quote jitter "${phrase}"

quote inline-trend "$(trend "$(failures bases-inlining)" "$(failures hones-inlining)")"
quote inline-relay "$(relays hones-inlining)"
quote inline-all-trend "$(trend "$(declines bases-inlining)" "$(declines hones-inlining)")"
quote splits-trend "$(trend "$(splits bases-inlining)" "$(splits hones-inlining)")"

quote ops-base "$(stages bases-calls stateless)"
quote ops-hone "$(stages hones-calls stateless)"
quote cold-least "$(echo "${rows}" | awk '
    $1 == "stateless" && (!n || $4 > m) { m = $4; n = 1 }
    END { printf "%.0f\\%%", (1 - m) * 100 }')"

# How many stream pipelines the twelve benchmarks build between them,
# counted as the stream sources their code constructs, so that the prose
# states the scale of the suite from the suite rather than from memory.
sources='(Long|Int|Double)?Stream\.(of|iterate|generate|range|rangeClosed|concat|empty)\('
sources="${sources}"'|Arrays\.stream\(|\.stream\(\)|\.chars\(\)|\.lines\(\)'
sources="${sources}"'|\.codePoints\(\)|\.splitAsStream\('
found=$(${GREP} -oE "${sources}" sabj25/src/main/Main.java | wc -l)
quote suite-pipelines "$(echo "${found}" | tr -d ' ')"
