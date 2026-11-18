#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Checks that make-scan.sh leaves no CSV and fails when the download fails.

set -e -o pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT
mkdir -p "${tmp}/bin" "${tmp}/run"
printf '#!/bin/sh\nexit 22\n' > "${tmp}/bin/curl"
chmod +x "${tmp}/bin/curl"
cp "${here}/corpus.txt" "${here}/analyze.awk" "${tmp}/run/"
mkdir -p "${tmp}/sdk"
slug=$(head -1 "${here}/corpus.txt" | cut -f1 -d' ' | sed 's/[.:]/_/g')
csv="scans/01+${slug}.csv"
cd "${tmp}/run"
status=0
HOME="${tmp}/sdk" PATH="${tmp}/bin:${PATH}" JVM=none \
    bash "${here}/make-scan.sh" "${csv}" >/dev/null 2>&1 || status=$?
if [ "${status}" -eq 0 ]; then
    echo "FAIL: make-scan.sh exited zero after a failed download" >&2
    exit 1
fi
if [ -e "${csv}" ]; then
    echo "FAIL: make-scan.sh left ${csv} after a failed download" >&2
    exit 1
fi
echo "ok: failed download leaves no scan and fails"
