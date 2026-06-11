#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

n=$(basename "${csv}")
n=${n%.*}
v=$(echo "${n}" | cut -f2 -d'+')

# shellcheck disable=SC1091
source ../sdk-use.sh "${v}"

rm -rf src
mkdir -p src
cp -r sabj25/src/main src/main

mvn --batch-mode --errors --fail-fast clean compile \
    "-Djvm.version=$(echo "${v}" | cut -f1 -d.)" \
    "-Diterations=${ITERATIONS}" "-Dwarmups=${WARMUPS}"

methods=$(${GREP} -oP 'public long \K[A-Za-z0-9]+' src/main/Main.java | sort -u | paste -sd, -)

strm=soap26-paper/streamliner
rm -rf "${strm}/src/main/java/dk/casa/streamliner/jmh" "${strm}/src/main/java/org/eolang"
${SED} -i '/com.ibm.wala.core/{n;s|<version>.*</version>|<version>1.5.5</version>|}' "${strm}/pom.xml"
if git -C soap26-paper apply --check "$(pwd)/streamliner.patch" 2>/dev/null; then
    git -C soap26-paper apply "$(pwd)/streamliner.patch"
fi
cp TransformSabj25.java "${strm}/src/main/java/dk/casa/streamliner/asm/TransformSabj25.java"

opts=()
for p in java.util java.lang.reflect java.lang.ref java.lang java.util.stream; do
    opts+=("--add-opens java.base/${p}=ALL-UNNAMED")
done
export MAVEN_OPTS="${opts[*]}"

mvn --batch-mode --errors --fail-fast -f "${strm}/pom.xml" clean compile

cp -R target/classes/. "${strm}/out/classes/"

report=$(pwd)/target/streamlined.txt
mvn --batch-mode --errors -f "${strm}/pom.xml" exec:java \
    "-Dexec.mainClass=dk.casa.streamliner.asm.TransformSabj25" \
    "-Dexec.cleanupDaemonThreads=false" \
    "-Dexec.args=$(pwd)/${strm}/out/classes/sabj25/Main.class ${methods} ${report}" \
    || echo "Streamliner failed to transform sabj25.Main entirely; the table will show n/a"
unset MAVEN_OPTS
touch "${report}"

cp "${strm}/out/classes/sabj25/Main.class" target/classes/sabj25/Main.class

fused=$( (${GREP} ',ok$' "${report}" || true) | cut -f1 -d, | paste -sd'|' -)
if [ -z "${fused}" ]; then
    ${PRINTF} '"Benchmark","Mode","Threads","Samples","Score","Score Error (99.9%%)","Unit"\n' > target/results.csv
else
    mvn --batch-mode --errors --fail-fast package -Dmaven.main.skip \
        "-Djvm.version=$(echo "${v}" | cut -f1 -d.)" \
        "-Dbenchmarks=sabj25.Main.(${fused})\$" \
        "-Diterations=${ITERATIONS}" "-Dwarmups=${WARMUPS}"
fi

mkdir -p "$(dirname "${csv}")"
cp target/results.csv "${csv}"
cp "${report}" "${csv%.csv}.methods"
