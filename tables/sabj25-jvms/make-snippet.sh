#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

name=$(basename "${tex}")
name=${name%.*}

mkdir -p "$(dirname "${tex}")"

{
    ${PRINTF} '\\begin{ffcode}[basicstyle=\\scriptsize\\ttfamily,breaklines=true]\n'
    awk -v m="${name}" '
        /@Benchmark/ {
            line=$0; sub(/^    /, "", line); buf=line "\n";
            inside=1; depth=0; started=0; found=0; next
        }
        inside {
            line=$0; sub(/^    /, "", line); buf=buf line "\n"
            if ($0 ~ "long " m "\\(") found=1
            depth += gsub(/{/, "{") - gsub(/}/, "}")
            if (depth > 0) started=1
            if (started && depth == 0) {
                if (found) { printf "%s", buf; exit }
                inside=0; buf=""
            }
        }
    ' sabj25/src/main/Main.java
    ${PRINTF} '\\end{ffcode}\n'
} > "${tex}"
