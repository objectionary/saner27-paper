#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

must=(
    tables/moller-jvms/adiffs
    tables/streamliner-jvms
    tables/megamorphic-jvms/adiffs
    tables/mapMulti-jvms/adiffs
    tables/flatMap-jvms/adiffs
    tables/streamliner-vs-hone/old.csv
    tables/streamliner-vs-hone/new.csv
)
for f in "${must[@]}"; do
    if [ ! -e "${f}" ]; then
        echo "⚠️ The file is absent: ${f}"
        exit 1
    fi
done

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
done < <($(FIND) tables/moller-jvms/adiffs -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2<5)"
        "${csv} (\$4/\$2>=0)"
        "${csv} (\$3<20)"
        "${csv} (\$3>=0)"
        "${csv} (\$5<20)"
        "${csv} (\$5>=0)"
    )
done < <($(FIND) tables/streamliner-jvms -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2>5)"
        "${csv} (\$8/\$6>5)"
        "${csv} (\$3<20)"
        "${csv} (\$5<20)"
        "${csv} (\$7<20)"
        "${csv} (\$9<20)"
    )
done < <($(FIND) tables/megamorphic-jvms/adiffs -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2>1)"
        "${csv} (\$8/\$6>2)"
        "${csv} (\$3<20)"
        "${csv} (\$5<20)"
        "${csv} (\$7<20)"
        "${csv} (\$9<20)"
    )
done < <($(FIND) tables/flatMap-jvms/adiffs -maxdepth 1 -name '*.csv')

while IFS= read -r csv; do
    premises+=(
        "${csv} (\$4/\$2>0.5)"
        "${csv} (\$8/\$6>0.75)"
        "${csv} (\$3<20)"
        "${csv} (\$5<20)"
        "${csv} (\$7<20)"
        "${csv} (\$9<20)"
    )
done < <($(FIND) tables/mapMulti-jvms/adiffs -maxdepth 1 -name '*.csv')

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
            print "⚠️ Premise \"'"${condition}"'\" failed for line in '"${csv}"':", $0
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

ratios=(
    # Streamliner results with old JVM:
    'old.csv allMatch 2,4 <0.5'
    'old.csv filterCount 2,4 >1.75' # they are slow
    'old.csv filterMapCount 2,4 >1.75' # they are slow
    'old.csv megamorphicMaps 2,4 <0.1'
    'old.csv megamorphicFilters 2,4 <0.1'

    # Hone results with old JVM:
    'old.csv allMatch 2,6 >0.75' # we don't optimize this one
    'old.csv filterCount 2,6 <1.25' # we are not degrading the performance
    'old.csv filterMapCount 2,6 <1.25' # we are not degrading the performance
    'old.csv megamorphicMaps 2,6 <0.1'
    'old.csv megamorphicFilters 2,6 <0.1'

    # Streamliner results with new JVM:
    'new.csv allMatch 2,4 <0.5'
    'new.csv filterCount 2,4 >1.75' # they are slow
    'new.csv filterMapCount 2,4 >1.75' # they are slow
    'new.csv megamorphicMaps 2,4 <0.1'
    'new.csv megamorphicFilters 2,4 <0.1'

    # Hone results with old JVM:
    'new.csv allMatch 2,6 >0.75' # we don't optimize this one
    'new.csv filterCount 2,6 <1.25' # we are not degrading the performance
    'new.csv filterMapCount 2,6 <1.25' # we are not degrading the performance
    'new.csv megamorphicMaps 2,6 <0.1'
    'new.csv megamorphicFilters 2,6 <0.1'
)
for ln in "${ratios[@]}"; do
    csv=$(echo "${ln}" | cut -f1 -d' ')
    bench=$(echo "${ln}" | cut -f2 -d' ')
    fields=$(echo "${ln}" | cut -f3 -d' ')
    bi=$(echo "${fields}" | cut -f1 -d',')
    ai=$(echo "${fields}" | cut -f2 -d',')
    formula=$(echo "${ln}" | cut -f4 -d' ')
    before=$(${GREP} -F "${bench}," tables/streamliner-vs-hone/old.csv | cut "-f${bi}" -d',')
    after=$(${GREP} -F "${bench}," tables/streamliner-vs-hone/old.csv | cut "-f${ai}" -d',')
    ratio=$(perl -E "say ${after} / ${before}")
    if awk "BEGIN {exit !($ratio ${formula})}"; then
        echo "${bench} on ${csv}:${fields} has correct ratio: ${ratio} (${formula})"
    else
        echo "⚠️ ${bench} on ${csv}:${fields} reported wrong ratio: ${ratio} (must be ${formula})"
        exit 1
    fi
done

if [ ! "100\\endinput" == "$(cat .env/numbers.tex)" ]; then
    echo "⚠️ You should run it with NUMBERS=100"
    exit 1
fi
