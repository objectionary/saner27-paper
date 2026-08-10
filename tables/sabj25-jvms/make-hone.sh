#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

n=$(basename "${csv}")
n=${n%.*}
v=$(echo "${n}" | cut -f2 -d'+')

# shellcheck disable=SC1091
source ./ratios.sh

# shellcheck disable=SC1091
source ../sdk-use.sh "${v}"

rm -rf src
mkdir -p src
cp -r sabj25/src/main src/main

mvn --update-snapshots --batch-mode --errors --fail-fast -Phone clean package \
    "-Djvm.version=$(echo "${v}" | cut -f1 -d'.')" \
    "-Dhone.version=${HONE_VERSION}" \
    "-Djeo.version=${JEO_VERSION}" \
    "-Dphino.version=${PHINO_VERSION}" \
    "-Diterations=${ITERATIONS}" "-Dwarmups=${WARMUPS}"

java -jar target/benchmark.jar -bm ss -wi 0 -f "${FORKS}" -i 1 \
    -rf csv -rff target/results-cold.csv

java -jar target/benchmark.jar -jvmArgsAppend "$(tuned)" \
    -r 100ms -w 100ms -i "${ITERATIONS}" -wi "${WARMUPS}" \
    -rf csv -rff target/results-tuned.csv

rm -f target/inlining-*.log
java -jar target/benchmark.jar 'sabj25.Main.stateless$' -f 1 -i 1 -wi 1 \
    -r 100ms -w 100ms \
    -jvmArgsAppend "-XX:+UnlockDiagnosticVMOptions -XX:+PrintInlining -XX:+LogVMOutput -XX:LogFile=target/inlining-%p.log"

mkdir -p "$(dirname "${csv}")"
cp target/results.csv "${csv}"
cold="${csv/hones/hones-cold}"
mkdir -p "$(dirname "${cold}")"
cp target/results-cold.csv "${cold}"
tune="${csv/hones/hones-tuned}"
mkdir -p "$(dirname "${tune}")"
cp target/results-tuned.csv "${tune}"
inline="${csv/hones/hones-inlining}"
mkdir -p "$(dirname "${inline}")"
digest "$(${FIND} target -maxdepth 1 -name 'inlining-*.log' | head -1)" > "${inline%.csv}.txt"
ops="${csv/hones/hones-ops}"
mkdir -p "$(dirname "${ops}")"
operations target/classes/sabj25/Main.class > "${ops%.csv}.txt"
