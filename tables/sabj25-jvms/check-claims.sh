#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# This script verifies that the claims the paper makes about the benchmark
# table hold for the freshly collected data; every check mirrors one
# sentence of tex/results.tex (or the abstract), and a failing check means
# the data contradicts the prose, so the prose must be revised.

# shellcheck disable=SC1091
source ./ratios.sh

fail() {
    echo "⚠️ $1"
    exit 1
}

# A compiler configured to win has to be configured on every column, not only
# on the ones whose compiler is C2. This reads the flags rather than the
# scores, because the claim is about how the JVMs were configured, and because
# what the configuration buys is a few percent that no cheap run can resolve;
# it therefore stands ahead of the measurements, so that a column tuned for
# the wrong compiler is named before a run rather than after one. Graal parses
# the C2 budgets and acts on none of them, so a Graal column carrying those
# names is the one stock column in a table the text calls tuned throughout,
# which is how it read before:
while read -r key; do
    case "${key}" in
        *-graal) ;;
        *) continue ;;
    esac
    case "$(tuned "${key}")" in
        *-XX:MaxInlineLevel*|*-XX:FreqInlineSize*|*-XX:InlineSmallCode*)
            fail "${key} is tuned with C2 inlining flags, which Graal parses without acting on, while the text calls its column tuned"
            ;;
    esac
    case "$(tuned "${key}")" in
        *-Djdk.graal.*) ;;
        *)
            fail "${key} is given no inlining budget its compiler reads, while the text calls its column tuned"
            ;;
    esac
done < <(keys)

rows=$(ratios)
[ -n "${rows}" ] || fail "no benchmark ratios found in csvs/, there is nothing to check the claims against"

# The worst warm slowdown anywhere in the table. The abstract compares it with
# the best gain, and confines both to the steady state, since the cold regime
# has a paragraph of its own further down:
crest=$(echo "${rows}" | awk '{ if ($3 > m) m = $3 } END { printf "%.3f", m }')

slow=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && $3 >= 1 { n++ }
    END { print n + 0 }')
[ "${slow}" -le 1 ] \
    || fail "${slow} fusible cells fail to speed up when warm, while the text allows a single exception"

best=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; b = $1; n = 1 }
    END { print b }')
[ "${best}" == 'stateless' ] \
    || fail "the largest warm gain belongs to ${best}, while the text credits stateless"

# How many of these cells rise above 1.1 is left to the prose, which renders
# the count; what the prose does claim is that fusion leaves these benchmarks
# intact, and the table paints a cell red once it passes 1.25:
red=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && $3 > 1.25 { n++ }
    END { print n + 0 }')
[ "${red}" -eq 0 ] \
    || fail "${red} non-fusible warm cells exceed 1.25, while the text presents fusion as leaving these benchmarks intact"

chill=$(echo "${rows}" | awk '
    $1 == "stateless" && (!n || $4 < m) { m = $4; n = 1 }
    END { printf "%.3f", m }')
awk -v c="${chill}" 'BEGIN { exit !(c < 1) }' \
    || fail "stateless never speeds up when cold (best ratio ${chill}), while the text claims it still does"

least=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; n = 1 }
    END { printf "%.3f", m }')
frost=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $4 < m) { m = $4; n = 1 }
    END { printf "%.3f", m }')
awk -v c="${frost}" -v w="${least}" 'BEGIN { exit !(c >= w) }' \
    || fail "the best cold ratio ${frost} beats the best warm ratio ${least}, while the text claims cold gains shrink"

# The text discusses one cell when it discusses the cold regime, the one
# that loses most, and claims that the compiler recovers on it what the
# interpreter pays; which benchmark holds that cell is left to the data:
read -r chilled onjvm < <(echo "${rows}" | awk '
    (!n || $4 > m) { m = $4; b = $1; j = $2; n = 1 }
    END { print b, j }')
warm=$(echo "${rows}" | awk -v b="${chilled}" -v j="${onjvm}" '
    $1 == b && $2 == j { printf "%.3f", $3 }')
chill=$(echo "${rows}" | awk -v b="${chilled}" -v j="${onjvm}" '
    $1 == b && $2 == j { printf "%.3f", $4 }')
awk -v w="${warm}" -v c="${chill}" 'BEGIN { exit !(w < c) }' \
    || fail "${chilled} on ${onjvm} loses as much warm (${warm}) as cold (${chill}), while the text claims the JIT recovers the indirection"

awk -v p="${crest}" -v w="${least}" 'BEGIN { exit !((p - 1) <= (1 - w) / 2) }' \
    || fail "the worst warm slowdown ${crest} is comparable to the best gain ${least}, while the abstract claims otherwise"

lazy=$(echo "${rows}" | awk '
    $1 == "stateless" && $5 <= $3 { n++ }
    END { print n + 0 }')
[ "${lazy}" -eq 0 ] \
    || fail "on ${lazy} JVMs tuning the JIT cuts more of the stateless time than fusion does, while the text claims fusion cuts more"

drift=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && $6 > 0 && (!n || $7 / $6 > m) { m = $7 / $6; n = 1 }
    END { printf "%.3f", m }')
awk -v v="${drift}" 'BEGIN { exit !(v < 1.05) }' \
    || fail "a fused benchmark allocates ${drift} of what it allocated before fusion, while the text quotes that drift as small and rules allocation out as the mechanism"

awk -v b="$(failures bases-inlining)" -v h="$(failures hones-inlining)" \
    'BEGIN { exit !(b > h) }' \
    || fail "the compiler refuses the sink dispatch no less often after fusion than before it, while the text claims the refusals at that site fall"

while read -r bench; do
    base=$(stages bases-ops "${bench}")
    fused=$(stages hones-ops "${bench}")
    if [ -z "${base}" ] || [ -z "${fused}" ]; then
        fail "no operation count for ${bench}, so the text cannot say how many operations fusion removed"
    fi
    [ "${fused}" -lt "${base}" ] \
        || fail "${bench} constructs ${fused} stream operations after fusion against ${base} before it, while the text claims fusion removes operations from it"
done < <(fusible | tr ' ' '\n')

fell=$(echo "${rows}" | awk '{ print $1 }' | sort -u | while read -r bench; do
    base=$(stages bases-ops "${bench}")
    fused=$(stages hones-ops "${bench}")
    if [ -n "${base}" ] && [ -n "${fused}" ] && [ "${fused}" -lt "${base}" ]; then
        echo "${bench} 1"
    else
        echo "${bench} 0"
    fi
done)
read -r shrunk intact <<< "$(echo "${rows}" | awk -v f="${fell}" '
    BEGIN {
        n = split(f, ls, "\n")
        for (i = 1; i <= n; i++) { split(ls[i], p, " "); d[p[1]] = p[2] }
    }
    d[$1] == 1 { a += $3; na++ }
    d[$1] != 1 { b += $3; nb++ }
    END { if (na && nb) { printf "%.3f %.3f", a / na, b / nb } }')"
if [ -z "${shrunk}" ] || [ -z "${intact}" ]; then
    fail "either every benchmark lost operations to fusion or none did, so the text cannot correlate the two"
fi
awk -v c="${shrunk}" -v k="${intact}" 'BEGIN { exit !(c < k) }' \
    || fail "the benchmarks that lost operations average ${shrunk} warm against ${intact} for those that kept theirs, while the text claims time falls where operations do"

awk -v b="$(splits bases-inlining)" -v h="$(splits hones-inlining)" \
    'BEGIN { exit !(b > h) }' \
    || fail "fusion leaves no fewer split receiver profiles than the original pipeline, while the text claims it narrows the type profile"

sure=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    fu[$1] && (!n || $3 < m) { m = $3; h = $11; n = 1 }
    END { printf "%.3f", h }')
awk -v h="${sure}" 'BEGIN { exit !(h < 1) }' \
    || fail "the best warm ratio reaches ${sure} at the top of its interval, so the table cannot tell the headline gain from no change"

frigid=$(echo "${rows}" | awk '
    $1 == "stateless" && (!n || $4 < m) { m = $4; h = $9; n = 1 }
    END { printf "%.3f", h }')
awk -v h="${frigid}" 'BEGIN { exit !(h < 1) }' \
    || fail "the best cold stateless ratio reaches ${frigid} at the top of its interval, while the text claims a cold speedup"

# The interpreted regime is where the text separates work removed from a
# compiler decision, so stateless has to speed up under "-Xint" on every
# JVM and the weakest of those gains has to clear its own interval before
# the text may quote it against the warm gain; which of the two mechanisms
# that comparison credits is left to make-quotes.sh, which renders the
# sentence from the same numbers rather than asserting either:
read -r bleak brim <<< "$(echo "${rows}" | awk '
    $1 == "stateless" && $12 > 0 && (!n || $12 > m) { m = $12; h = $14; n = 1 }
    END { if (n) printf "%.3f %.3f", m, h }')"
if [ -z "${bleak}" ]; then
    fail "no interpreted measurement for stateless, so the text cannot rule the compiler out"
fi
awk -v c="${bleak}" 'BEGIN { exit !(c < 1) }' \
    || fail "stateless reaches ${bleak} under -Xint on some JVM, while the text claims fusion removes interpreted time on all of them"
awk -v h="${brim}" 'BEGIN { exit !(h < 1) }' \
    || fail "the weakest interpreted stateless ratio reaches ${brim} at the top of its interval, so the run cannot tell that gain from no change"

echo "👍🏻 the benchmark table supports every claim of the results narrative"
