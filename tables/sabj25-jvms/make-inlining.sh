#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The inlining excerpt of the results section: the decisions that the
# just-in-time compiler of the first JVM of jvms.txt reported for the
# stream call sites of the "stateless" benchmark, before and after
# fusion, most frequent first, with the package name dropped and the
# number of occurrences in brackets.

# shellcheck disable=SC1091
source ./ratios.sh

excerpt() {
    local digest
    digest=$(digested "$1")
    (
        ${PRINTF} '%s\n' '\begin{ffcode}'
        ${GREP} -F '::' "${digest}" | head -3 | ${SED} -E \
            's|^ *([0-9]+) java\.util\.stream\.(\S+) \([0-9]+ bytes\) (.+)$|\2\n  \3 [\1]|'
        ${PRINTF} '%s\n' '\end{ffcode}'
    ) > "$2"
    echo "Excerpt $2 came from ${digest}"
}

excerpt bases-inlining inlining-base.tex
excerpt hones-inlining inlining-hone.tex
