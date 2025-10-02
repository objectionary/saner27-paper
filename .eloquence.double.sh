#!/bin/bash
#
# SPDX-FileCopyrightText: Copyright (c) Yegor Bugayenko, 2025
# SPDX-License-Identifier: MIT

tex=$1

perl -i -pe "s/\|(.+?)\|/\\\ff{\1}/g" "${tex}"
