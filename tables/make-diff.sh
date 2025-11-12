#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

n=$(basename "${csv}")
n=${n%.*}

mkdir -p "$(dirname "${csv}")"

printf "%f,%f,%f,%f\n" \
    "$(grep -F '.loop' "before/${n}.csv" | cut -f5 -d ',')" \
    "$(grep -F '.map' "before/${n}.csv" | cut -f5 -d ',')" \
    "$(grep -F '.loop' "after/${n}.csv" | cut -f5 -d ',')" \
    "$(grep -F '.map' "after/${n}.csv" | cut -f5 -d ',')" \
    > "${csv}"
