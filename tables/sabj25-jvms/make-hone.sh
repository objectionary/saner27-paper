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

# Hone 0.31.0 made jeo verify every class it assembles, against a classpath
# that holds the module's own target/classes and nothing else, so a class
# touching any dependency is refused for a type the verifier cannot find
# rather than for anything wrong with it. The check is skipped here, which
# is what every earlier version of Hone did, and the harness makes a
# stronger one of its own by running what it rewrote:
mvn --update-snapshots --batch-mode --errors --fail-fast -Phone clean package \
    "-Djvm.version=$(echo "${v}" | cut -f1 -d'.')" \
    "-Dhone.version=${HONE_VERSION}" \
    "-Djeo.version=${JEO_VERSION}" \
    "-Dphino.version=${PHINO_VERSION}" \
    "-Dhone.skip-verification=true" \
    "-Diterations=${ITERATIONS}" "-Dwarmups=${WARMUPS}" "-Dslice=${SLICE}ms"

java -jar target/benchmark.jar -bm ss -wi 0 -f "${FORKS}" -i 1 \
    -rf csv -rff target/results-cold.csv

# The cold regime above still compiles: a single invocation over a million
# items crosses every back-edge threshold, so C1 and C2 both run and the
# driving loop is swapped on-stack partway through the measurement. This run
# adds "-Xint", where nothing is compiled at all, so a gain measured here is
# work the item's path no longer performs and cannot be a compiler decision.
# Every benchmark runs here, although interpreting the whole suite over a
# million items costs hours, since which of them fusion shortens is known
# only once Hone has run, and a set picked in advance would be a choice the
# interpreted claims could be suspected of resting on.
java -jar target/benchmark.jar 'sabj25.Main.' \
    -bm ss -wi 0 -f "${FORKS}" -i 1 \
    -jvmArgsAppend "-Xint" \
    -rf csv -rff target/results-int.csv

# The warm regime, which is the column the main claim rests on. Its fork
# count is passed here instead of being left to the "@Fork" of the cloned
# harness, since a compiler that settles into a different steady state from
# one process to the next is averaged out by forks, and without this flag the
# only way to buy more of them would be REPEAT, which re-measures every other
# regime and every other table too.
java -jar target/benchmark.jar -jvmArgsAppend "$(tuned "${v}")" \
    -f "${WARM_FORKS}" -r "${SLICE}ms" -w "${SLICE}ms" -i "${ITERATIONS}" -wi "${WARMUPS}" \
    -rf csv -rff target/results-tuned.csv

rm -f target/inlining-*.log
java -jar target/benchmark.jar 'sabj25.Main.stateless$' -f 1 -i 1 -wi 1 \
    -r "${SLICE}ms" -w "${SLICE}ms" \
    -jvmArgsAppend "-XX:+UnlockDiagnosticVMOptions -XX:+PrintInlining -XX:+LogVMOutput -XX:LogFile=target/inlining-%p.log"

mkdir -p "$(dirname "${csv}")"
cp target/results.csv "${csv}"
cold="${csv/hones/hones-cold}"
mkdir -p "$(dirname "${cold}")"
cp target/results-cold.csv "${cold}"
int="${csv/hones/hones-int}"
mkdir -p "$(dirname "${int}")"
cp target/results-int.csv "${int}"
tune="${csv/hones/hones-tuned}"
mkdir -p "$(dirname "${tune}")"
cp target/results-tuned.csv "${tune}"
inline="${csv/hones/hones-inlining}"
mkdir -p "$(dirname "${inline}")"
digest "$(${FIND} target -maxdepth 1 -name 'inlining-*.log' | head -1)" > "${inline%.csv}.txt"
ops="${csv/hones/hones-ops}"
mkdir -p "$(dirname "${ops}")"
operations target/classes/sabj25/Main.class > "${ops%.csv}.txt"
