#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# Rebuild corpus.txt, the sampling frame of the frequency study, printing one
# Maven coordinate per line. The frame has two strata. First come the
# stream-intensive libraries of seeds.txt, chosen by hand because collections,
# reactive, and functional libraries are where stream pipelines are expected to
# live. Then come the artifacts pinned by two widely used dependency BOMs,
# ranked by how many packages depend on them according to deps.dev and kept
# only when they publish a jar that holds classes, which is the broad slice of
# the ecosystem the hand-picked stratum cannot speak for. The result is
# committed, so the study replays without querying either service again;
# re-run this script only to move the frame, and say so in the paper when you do.
#
# Usage: ./make-corpus.sh [total] > corpus.txt

total=${1:-500}

GREP=${GREP:-grep}
SED=${SED:-sed}
PRINTF=${PRINTF:-printf}
AWK=$(command -v gawk || echo awk)

BOMS=(
    'org.springframework.boot:spring-boot-dependencies:3.3.4'
    'io.quarkus:quarkus-bom:3.15.1'
)

# Where Maven Central keeps the given coordinate, with the given extension.
url() {
    local coord=$1
    local group artifact version
    group=$(echo "${coord}" | cut -f1 -d: | ${SED} 's:\.:/:g')
    artifact=$(echo "${coord}" | cut -f2 -d:)
    version=$(echo "${coord}" | cut -f3 -d:)
    echo "https://repo1.maven.org/maven2/${group}/${artifact}/${version}/${artifact}-${version}.$2"
}

# How many packages depend on the given coordinate, according to deps.dev, or
# zero when the service does not know it. An unranked artifact drops to the
# bottom of the frame rather than stopping the build.
dependents() {
    local coord=$1
    local group artifact version body count
    group=$(echo "${coord}" | cut -f1 -d:)
    artifact=$(echo "${coord}" | cut -f2 -d:)
    version=$(echo "${coord}" | cut -f3 -d:)
    body=$(curl -fsSL --max-time 20 \
        "https://api.deps.dev/v3alpha/systems/maven/packages/${group}%3A${artifact}/versions/${version}:dependents" \
        2>/dev/null || true)
    count=$(echo "${body}" | ${SED} -n 's/.*"dependentCount":[ ]*\([0-9]*\).*/\1/p' | head -1)
    echo "${count:-0}"
}

# Whether Maven Central serves a jar for the given coordinate. Artifacts
# published as a pom only, and coordinates the BOM pins but never releases,
# would otherwise enter the corpus as libraries of zero classes.
released() {
    curl -fsI --max-time 20 -o /dev/null "$(url "$1" jar)" 2>/dev/null
}

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT

test -f seeds.txt || { echo "no seeds.txt beside this script, the first stratum of the corpus is missing" >&2; exit 1; }
${GREP} -v '^[[:space:]]*$' seeds.txt > "${work}/seeds"
seeded=$(wc -l < "${work}/seeds" | tr -d ' ')
echo "seeded the corpus with ${seeded} stream-intensive libraries" >&2

: > "${work}/candidates"
for bom in "${BOMS[@]}"; do
    curl -fsSL --max-time 60 "$(url "${bom}" pom)" -o "${work}/bom.pom"
    ${AWK} -f managed.awk "${work}/bom.pom" >> "${work}/candidates"
    echo "read $(wc -l < "${work}/candidates" | tr -d ' ') managed dependencies after ${bom}" >&2
done
# shellcheck disable=SC2016
${AWK} -F: '!seen[$1 ":" $2]++' "${work}/candidates" \
    | ${GREP} -v -F -f <(cut -f1,2 -d: "${work}/seeds" | ${SED} 's/$/:/') \
    > "${work}/pool" || true
echo "pooled $(wc -l < "${work}/pool" | tr -d ' ') distinct candidates" >&2

asked=0
while read -r coord; do
    ${PRINTF} '%s %s\n' "$(dependents "${coord}")" "${coord}"
    asked=$((asked + 1))
    if [ "$((asked % 200))" -eq 0 ]; then
        echo "asked deps.dev about ${asked} candidates" >&2
    fi
done < "${work}/pool" | ${AWK} 'NF == 2' | sort -s -k1,1 -rn > "${work}/ranked"
echo "ranked $(wc -l < "${work}/ranked" | tr -d ' ') candidates by dependents" >&2

cat "${work}/seeds"
kept=0
while read -r _ coord; do
    [ "$((seeded + kept))" -lt "${total}" ] || break
    if released "${coord}"; then
        echo "${coord}"
        kept=$((kept + 1))
    fi
done < "${work}/ranked"
echo "kept ${kept} released artifacts, for a corpus of $((seeded + kept))" >&2
