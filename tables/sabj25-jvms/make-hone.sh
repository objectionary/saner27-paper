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

mvn --update-snapshots --batch-mode --errors --fail-fast -Phone clean package \
    "-Djvm.version=$(echo "${v}" | cut -f1 -d'.')" \
    "-Dhone.version=${HONE_VERSION}" \
    "-Djeo.version=${JEO_VERSION}" \
    "-Dphino.version=${PHINO_VERSION}" \
    "-Diterations=${ITERATIONS}" "-Dwarmups=${WARMUPS}"

mkdir -p "$(dirname "${csv}")"
cp target/results.csv "${csv}"
