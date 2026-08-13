#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Installs into the image the TeX Live packages that DEPENDS.txt lists. The
# tlnet mirror now and then fails to serve a few of them, while "tlmgr install"
# reports success anyway, so every attempt is verified and repeated; without
# this check the paper breaks at the very last step of the whole experiment,
# hours after the package went missing.

set -e -o pipefail

readarray -t packages < <(cut -d' ' -f2 DEPENDS.txt | uniq)

tlmgr option repository "${TL_URL}"
tlmgr --verify-repo=none update --self

for _ in 1 2 3; do
    tlmgr --verify-repo=none install "${packages[@]}" || true
    tlmgr --verify-repo=none update "${packages[@]}" || true
    if tlmgr info --only-installed --data name "${packages[@]}" > /dev/null; then
        echo "All ${#packages[@]} TeX Live packages of DEPENDS.txt are installed"
        exit 0
    fi
done

echo "Some TeX Live packages of DEPENDS.txt could not be installed" >&2
exit 1
