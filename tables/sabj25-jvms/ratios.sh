#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# The benchmarks whose pipelines consist mostly of fusible per-item
# operations, as classified in the results section of the paper, together
# with a function that prints the warm and cold ratios of every cell of
# the benchmark table, one "bench jvm warm cold" line per benchmark and
# JVM pair; make-quotes.sh and check-claims.sh both source this file.

fusible() {
    echo 'fold overhead sources stateless'
}

ratios() {
    local keys=()
    local labels=()
    local ln
    while IFS= read -r ln; do
        [ -z "${ln}" ] && continue
        keys+=("$(echo "${ln}" | awk '{print $4 "-" $2}')")
        labels+=("$(echo "${ln}" | awk '{print $1}')")
    done < <(head -"${VENDORS:-1}" jvms.txt)
    local i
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
}
