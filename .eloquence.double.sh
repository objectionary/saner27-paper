#!/usr/bin/env bash
#
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

tex=$1

perl -i -pe "s/\|(.+?)\|/\\\ff{\1}/g" "${tex}"

perl -i -0777 -pe "s/\\\begin\{tikzpicture\}.+?\\\end\{tikzpicture\}/picture skipped./smg" "${tex}"

perl -i -0777 -pe "s/\\\begin\{phiquation\}.+?\\\end\{phiquation\}/equation skipped./smg" "${tex}"
