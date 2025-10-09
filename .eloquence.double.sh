#!/usr/bin/env bash
#
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

tex=$1

perl -i -pe "s/\|(.+?)\|/\\\ff{\1}/g" "${tex}"

for t in tikzpicture phiquation figure; do
    perl -i -0777 -pe "s/\\\begin\{${t}\*?\}.+?\\\end\{${t}\*?\}/skipped./smg" "${tex}"
done
