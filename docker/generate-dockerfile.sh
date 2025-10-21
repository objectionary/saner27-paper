#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

file=$1

cp "$(dirname "$0")/Dockerfile.template" "${file}"

jvms=()
readarray -t -O "${#jvms[@]}" jvms < <(find tables/ -name jvms.txt -exec cat {} \; | cut -f2- -d ' ' | awk '{print $2"-"$1; print $3"-"$1}')
readarray -t -O "${#jvms[@]}" jvms < <(awk '{print $1"-zulu"}' tables/streamliner-jvms/versions.txt)
jvms+=( "$( head -3 tables/streamliner-vs-hone/jvm.txt | tail -1)-$( head -2 tables/streamliner-vs-hone/jvm.txt | tail -1)" )
jvms+=( "$( tail -1 tables/streamliner-vs-hone/jvm.txt)-$( head -2 tables/streamliner-vs-hone/jvm.txt | tail -1)" )

mapfile -t jvms < <(printf '%s\n' "${jvms[@]}" | sort | uniq)

runs=''
for jvm in "${jvms[@]}"; do
    runs=$(printf '%s\n%s' "${runs}" "RUN source \${HOME}/.sdkman/bin/sdkman-init.sh && echo Y | sdk install java ${jvm}")
done

export runs
perl -i -0777 -pe 's/\{\{ runs \}\}/\n$ENV{runs}\n/gs;' "${file}"
