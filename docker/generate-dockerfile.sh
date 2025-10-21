#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

file=$1

cp "$(dirname "$0")/Dockerfile.template" "${file}"

runs=''
while IFS= read -r ln; do
    jvm=$(echo "${ln}" | cut -f1 -d ' ')
    for f in {2..3}; do
        v=$(echo "${ln}" | cut "-f${f}" -d ' ')
        runs=$(printf '%s\n%s' "${runs}" "RUN source \${HOME}/.sdkman/bin/sdkman-init.sh && echo Y | sdk install java ${v}-${jvm}")
    done
done < <(find tables/ -name jvms.txt -exec cat {} \; | cut -f2- -d ' ' | sort | uniq)

export runs
perl -i -0777 -pe 's/\{\{ runs \}\}/\n$ENV{runs}\n/gs;' "${file}"
