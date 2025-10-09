#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

n=${csv//.out/}
v=$(echo "${n}" | cut -f2 -d'+')

# shellcheck disable=SC1091
source ../sdk-use.sh "${v}-${JVM_SUFFIX}"

make -C "${STREAMLINER_DIR}" clean out.csv

cp "${STREAMLINER_DIR}/out.csv" "${csv}"
