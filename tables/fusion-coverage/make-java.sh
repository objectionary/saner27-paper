#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The probe classes of the coverage matrix, one per cell, written beside the
# manifest that names them. Nothing here is random: the matrix is the same on
# every machine and in every re-run, since a cell is a question about the rule
# set and not a sample of anything.

cells=$1

rm -rf "${cells%.cells}"
mkdir -p "$(dirname "${cells}")"

count=$(perl ./probes.pl coverage "${cells%.cells}" "${cells}")

echo "Generated ${count} probes into ${cells%.cells}/"
