#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

out=$1

v=$(basename "${out}")
v=${v%.*}

# shellcheck disable=SC1091
source ../sdk-use.sh "${v}"

rm -rf src
mkdir -p src
cp -R sabj25/src/main src/main

mvn --batch-mode --errors --fail-fast clean compile \
    "-Djvm.version=$(echo "${v}" | cut -f1 -d.)"

methods=$(${GREP} -oP 'public long \K[A-Za-z0-9]+' src/main/Main.java | sort -u | paste -sd, -)
control=allMatch,count,filterCount,filterMapCount,megamorphicFilters,megamorphicMaps,sum,sumOfSquares,sumOfSquaresEven

strm=streamliner

opts=()
for p in java.util java.lang.reflect java.lang.ref java.lang java.util.stream; do
    opts+=("--add-opens java.base/${p}=ALL-UNNAMED")
done
export MAVEN_OPTS="${opts[*]}"

mvn --batch-mode --errors --fail-fast -f "${strm}/pom.xml" clean compile

cp -R target/classes/. "${strm}/out/classes/"

mkdir -p "$(dirname "${out}")"
mvn --batch-mode --errors -f "${strm}/pom.xml" exec:java \
    "-Dexec.mainClass=dk.casa.streamliner.asm.TransformSabj25" \
    "-Dexec.cleanupDaemonThreads=false" \
    "-Dexec.args=$(pwd)/${strm}/out/classes/sabj25/Main.class ${methods} $(pwd)/${out}" \
    || echo "Streamliner failed to transform sabj25.Main entirely"
touch "${out}"

mvn --batch-mode --errors -f "${strm}/pom.xml" exec:java \
    "-Dexec.mainClass=dk.casa.streamliner.asm.TransformSabj25" \
    "-Dexec.cleanupDaemonThreads=false" \
    "-Dexec.args=$(pwd)/${strm}/out/classes/dk/casa/streamliner/jmh/TestStreamOpt.class ${control} $(pwd)/${out%.*}.control" \
    || echo "Streamliner failed to transform its own TestStreamOpt entirely"
touch "${out%.*}.control"

if ${GREP} -qv ',ok$' "${out%.*}.control"; then
    echo "Warning: the control failed; Streamliner broke on its own benchmarks, the harness may be at fault"
fi
