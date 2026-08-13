#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

file=$1

cp "$(dirname "$0")/Dockerfile.template" "${file}"

# Every JVM the harnesses can ask for: the fourth column of each jvms.txt,
# which is the release the benchmarks measure, plus the one JVM some harnesses
# pin in their own Makefile to build with. Whatever the image lacks, sdk-use.sh
# downloads while the experiment runs, hours in, over a network that by then
# may be gone:
mapfile -t jvms < <( \
    { find tables/ -name jvms.txt -exec awk '{print $4"-"$2}' {} \; ; \
      grep -hoE '^JVM=[0-9][^ ]*' tables/*/Makefile | cut -d= -f2 ; } \
    | sort | uniq)

# Every JDK is a few hundred megabytes from a different vendor, and Docker
# throws away the whole layer when one of them times out, so each install gets
# three attempts before the build gives up on it:
runs=''
for jvm in "${jvms[@]}"; do
    runs=$(printf '%s\n%s' "${runs}" "RUN source /root/.sdkman/bin/sdkman-init.sh; for i in 1 2 3; do echo Y | sdk install java ${jvm} && exit 0; done; exit 1")
done

export runs
export phino="${PHINO_VERSION:?PHINO_VERSION is not set, run this script through the Makefile}"
perl -i -0777 -pe 's/\{\{ runs \}\}/\n$ENV{runs}\n/gs; s/\{\{ phino \}\}/$ENV{phino}/gs;' "${file}"
