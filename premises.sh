#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

premises=(
    "tables/moller-jvms/adiffs/zulu.csv (\$4/\$2>\$8/\$6)"
    "tables/moller-jvms/adiffs/zulu.csv (\$4/\$2<4)"
    "tables/moller-jvms/adiffs/zulu.csv (\$8/\$6<1.5)"
    "tables/moller-jvms/adiffs/zulu.csv (\$3<20)"
    "tables/moller-jvms/adiffs/zulu.csv (\$5<20)"
    "tables/moller-jvms/adiffs/zulu.csv (\$7<20)"
    "tables/moller-jvms/adiffs/zulu.csv (\$9<20)"
)

for ln in "${premises[@]}"; do
    csv=$(echo "${ln}" | cut -f1 -d' ')
    condition=$(echo "${ln}" | cut -f2- -d' ' | tr -d '()')
    if [ ! -f "${csv}" ]; then
        echo "Error: CSV file '${csv}' not found"
        exit 1
    fi
    awk -F',' -v cond="${condition}" '
    {
        if (!('"${condition}"')) {
            print "Error: Premise \"'"${condition}"'\" failed for line:", $0
            exit 1
        }
    }
    END {
        if (NR > 0) {
            print "Premise \"'"${condition}"'\" passed for '"${csv}"'"
        }
    }
    ' "${csv}" || exit 1
done
