#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# shellcheck disable=SC1091
source "${HOME}/.sdkman/bin/sdkman-init.sh"

while IFS= read -r ln; do
    jvm=$(echo "${ln}" | cut -f1 -d ' ')
    for f in {2..3}; do
        v=$(echo "${ln}" | cut "-f${f}" -d ' ')
        sdk install java "${v}-${jvm}" --default
    done
done < <(find tables/ -name jvms.txt -exec cat {} \; | cut -f2- -d ' ' | sort | uniq)
