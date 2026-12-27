#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# The raw data of every harness under the directory given, one path a line,
# which is what zenodo.sh archives: not only the CSV files, since the scans
# count operations into ".ops", Streamliner reports one outcome per method
# into ".methods" beside the ".control" that proves the fork still works, and
# the generated pipelines name in ".broken" whatever refused to run after
# being rewritten, and the benchmarks digest their stream operations and the
# inlining log of each run into ".txt" files under "-calls" and "-inlining".
# The paper quotes all of them, some as prose, and none of it is anywhere else.

set -e -o pipefail

${FIND:-find} "${1:-tables}" \
    -name '*.csv' -o -name '*.out' -o -name '*.ops' \
    -o -name '*.methods' -o -name '*.control' -o -name '*.broken' \
    -o -path '*-calls/*.txt' -o -path '*-inlining/*.txt'
