#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT
mkdir -p "${tmp}/t/sabj25-jvms/bases" "${tmp}/t/sabj25-jvms/hones"
printf 'a,b,c,d,e,0.010\na,b,c,d,e,0.250\na,b,c,d,e,0.040\n' > "${tmp}/t/sabj25-jvms/bases/x+j.csv"
printf 'a,b,c,d,e,0.020\na,b,c,d,e,0.030\n' > "${tmp}/t/sabj25-jvms/hones/x+j.csv"
PRINTF="printf" "${here}/count-mistake.sh" "${tmp}/out.tex" "${tmp}/t/" > /dev/null
got=$(cat "${tmp}/out.tex")
if [ "${got}" != '0.250\endinput' ]; then
    echo "Expected maximum 0.250, got ${got}" >&2
    exit 1
fi
echo "count-mistake.sh: OK"
