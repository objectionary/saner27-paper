#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Sum the per-library scan CSVs of the corpus into corpus-wide counters, so that
# every ratio the paper quotes in prose comes from the same scan as the tables.

SED=${SED:-sed}

# Print corpus-wide counters as "intops sinkfree beyond chains prior ext".
totals() {
    local coord csv intops sinkfree beyond chains prior ext
    local -a f
    intops=0; sinkfree=0; beyond=0; chains=0; prior=0; ext=0
    while read -r coord _; do
        [ -z "${coord}" ] && continue
        csv="scans/01+$(echo "${coord}" | ${SED} 's/[.:]/_/g').csv"
        [ -f "${csv}" ] || continue
        IFS=, read -r -a f < "${csv}"
        intops=$((intops + f[4])); sinkfree=$((sinkfree + f[5]))
        beyond=$((beyond + f[6])); chains=$((chains + f[7]))
        prior=$((prior + f[8])); ext=$((ext + f[9]))
    done < <(head -"${CORPUS:-1}" corpus.txt)
    ${PRINTF} '%d %d %d %d %d %d\n' \
        "${intops}" "${sinkfree}" "${beyond}" "${chains}" "${prior}" "${ext}"
}

# Print one "chains ext" line per library of the corpus, since the corpus
# samples libraries and not chains: the chains of one library share its coding
# style, its authors, and its pipelines, so they cannot be treated as
# independent observations of how often the extension is what makes a chain
# fusible. Libraries whose scan failed to download are skipped, the way
# totals() skips them.
clusters() {
    local coord csv
    local -a f
    while read -r coord _; do
        [ -z "${coord}" ] && continue
        csv="scans/01+$(echo "${coord}" | ${SED} 's/[.:]/_/g').csv"
        [ -f "${csv}" ] || continue
        IFS=, read -r -a f < "${csv}"
        ${PRINTF} '%d %d\n' "${f[7]}" "${f[9]}"
    done < <(head -"${CORPUS:-1}" corpus.txt)
}

# Print one count over another as a whole percentage, the way prose reads it.
share() {
    if [ "$2" -gt 0 ]; then
        per "$(perl -E "say $1 / $2 * 100")" 0
    else
        ${PRINTF} '\\tbd{n/a}'
    fi
}
