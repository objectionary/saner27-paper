#!/bin/bash
# SPDX-FileCopyrightText: Copyright (c) Yegor Bugayenko, 2025
# SPDX-License-Identifier: MIT

# Takes array and returns its average.
average() {
    local a=("$@")
    local s=0
    for n in "${a[@]}"; do
        s=$(perl -E "say ${s} + ${n}")
    done
    perl -E "say ${s} / ${#a[@]}"
}

# Takes array and returns its RSD (Relative Standard Deviation).
rsd() {
    local a=("$@")
    local n=${#a[@]}
    local sum=0
    for x in "${a[@]}"; do
        sum=$(perl -E "say ${sum} + ${x}")
    done
    local mean
    mean=$(perl -E "say ${sum} / ${n}")
    local sq=0
    for x in "${a[@]}"; do
        sq=$(perl -E "say ${sq} + (${x} - ${mean}) * (${x} - ${mean})")
    done
    local variance
    variance=$(perl -E "say ${sq} / ${n}")
    local stddev
    stddev=$(perl -E "say sqrt(${variance})")
    perl -E "say ${stddev} / ${mean} * 100"
}
