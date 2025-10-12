#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2>\$8/\$6)"
        "${csv} (\$4/\$2>1.0)"
        "${csv} (\$4/\$2<5)"
        "${csv} (\$8/\$6<1.5)"
        "${csv} (\$3<20)"
        "${csv} (\$3>=00)"
        "${csv} (\$5<20)"
        "${csv} (\$5>=0)"
        "${csv} (\$7<20)"
        "${csv} (\$7>=0)"
        "${csv} (\$9<20)"
        "${csv} (\$9>=0)"
    )
done < <(find tables/moller-jvms/adiffs -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2<5)"
        "${csv} (\$4/\$2>=0)"
        "${csv} (\$3<20)"
        "${csv} (\$3>=0)"
        "${csv} (\$5<20)"
        "${csv} (\$5>=0)"
    )
done < <(find tables/streamliner-jvms -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2>5)"
        "${csv} (\$8/\$6>5)"
        "${csv} (\$3<20)"
        "${csv} (\$5<20)"
        "${csv} (\$7<20)"
        "${csv} (\$9<20)"
    )
done < <(find tables/megamorphic-jvms/adiffs -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2>1)"
        "${csv} (\$8/\$6>2)"
        "${csv} (\$3<20)"
        "${csv} (\$5<20)"
        "${csv} (\$7<20)"
        "${csv} (\$9<20)"
    )
done < <(find tables/flatMap-jvms/adiffs -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2>0.5)"
        "${csv} (\$8/\$6>1)"
        "${csv} (\$3<20)"
        "${csv} (\$5<20)"
        "${csv} (\$7<20)"
        "${csv} (\$9<20)"
    )
done < <(find tables/mapMulti-jvms/adiffs -maxdepth 1 -name '*.csv')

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
            print "Error: Premise \"'"${condition}"'\" failed for line in '"${csv}"':", $0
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
