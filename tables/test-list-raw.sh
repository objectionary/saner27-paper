#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "${tmp}"' EXIT
mkdir -p "${tmp}/t/sabj25-jvms/bases-calls" "${tmp}/t/sabj25-jvms/hones-inlining"
printf 'fold map 3\n' > "${tmp}/t/sabj25-jvms/bases-calls/04+26.0.1-tem.txt"
printf '7 MapMultiConsumer::accept failed to inline\n' > "${tmp}/t/sabj25-jvms/hones-inlining/02+25.0.3-graal.txt"
printf '1 zulu 25.0.3 26.0.1\n' > "${tmp}/t/sabj25-jvms/jvms.txt"
got=$(FIND="find" "${here}/list-raw.sh" "${tmp}/t" | sed "s:^${tmp}/t/::" | sort | paste -sd ' ' -)
want='sabj25-jvms/bases-calls/04+26.0.1-tem.txt sabj25-jvms/hones-inlining/02+25.0.3-graal.txt'
if [ "${got}" != "${want}" ]; then
    echo "Expected the digests and nothing else, got '${got}'" >&2
    exit 1
fi
echo "list-raw.sh: OK"
