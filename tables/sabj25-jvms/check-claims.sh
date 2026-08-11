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

rows=$(ratios)
[ -n "${rows}" ] || fail "no benchmark ratios found in csvs/, there is nothing to check the claims against"

peak=$(echo "${rows}" | awk '{ if ($3 > m) m = $3; if ($4 > m) m = $4 } END { printf "%.3f", m }')
awk -v p="${peak}" 'BEGIN { exit !(p < 1.25) }' \
    || fail "the largest ratio ${peak} reaches the 1.25 red mark, while the text claims none does"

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

loud=$(echo "${rows}" | awk -v f="$(fusible)" '
    BEGIN { split(f, q, " "); for (i in q) fu[q[i]] = 1 }
    !fu[$1] && $3 > 1.1 { n++ }
    END { print n + 0 }')
[ "${loud}" -le 1 ] \
    || fail "${loud} non-fusible warm cells exceed 1.1, while the text isolates the largest to one JVM"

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

stiff=$(echo "${rows}" | awk '
    { if (!($1 in m) || $8 < m[$1]) m[$1] = $8 }
    END { for (b in m) if (m[b] > 1) print b }' | sort | xargs)
[ "${stiff}" == 'materialize' ] \
    || fail "the intervals convict '${stiff}' of a cold slowdown on every JVM, while the text names materialize alone"
loose=$(echo "${rows}" | awk '
    { if (!($1 in m) || $4 < m[$1]) m[$1] = $4 }
    END { for (b in m) if (m[b] > 1) print b }' | sort | xargs)
[ "${loose}" == 'materialize ordered' ] \
    || fail "the cold ratios above one belong to '${loose}', while the text explains them as materializing, manually traversed, and short-circuiting pipelines"

for bench in ${loose}; do
    warm=$(echo "${rows}" | awk -v b="${bench}" '
        $1 == b && (!n || $3 > m) { m = $3; n = 1 }
        END { printf "%.3f", m }')
    chill=$(echo "${rows}" | awk -v b="${bench}" '
        $1 == b && (!n || $4 > m) { m = $4; n = 1 }
        END { printf "%.3f", m }')
    awk -v w="${warm}" -v c="${chill}" 'BEGIN { exit !(w < c) }' \
        || fail "${bench} loses as much warm (${warm}) as cold (${chill}), while the text claims the JIT recovers the indirection"
done

awk -v p="${peak}" -v w="${least}" 'BEGIN { exit !((p - 1) <= (1 - w) / 2) }' \
    || fail "the worst slowdown ${peak} is comparable to the best gain ${least}, while the abstract claims otherwise"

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

echo "👍🏻 the benchmark table supports every claim of the results narrative"
