#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# One random program, seeded by the run number in the name of the file asked
# for, so that "javas/07+50.ops" and the classes beside it in "javas/07+50/"
# are the same program on every machine and in every re-run. The file asked
# for lists the stream operations the program uses.

ops=$1

n=$(basename "${ops}")
n=${n%.*}

mkdir -p "$(dirname "${ops}")"
rm -rf "${ops%.ops}"

perl ./pipelines.pl "$((10#${n%%+*}))" "${PIPELINES}" random "${ops%.ops}" "${ops}"

echo "Generated ${PIPELINES} pipelines into ${ops%.ops}/, using $(${GREP} -c . "${ops}") operations"
