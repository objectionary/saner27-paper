#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

tex=$1

name=$(basename "${tex}")
name=${name%.*}

mkdir -p "$(dirname "${tex}")"

{
    ${PRINTF} '\\begin{ffcode}[basicstyle=\\small\\ttfamily,breaklines=true]\n'
    awk -v m="${name}" '
        $0 ~ ("long " m "\\(") { method=1; next }
        method && $0 ~ /Arrays\.stream\(/ {
            match($0, /^ */); indent=RLENGTH; capture=1
        }
        capture {
            line=substr($0, indent + 1)
            if ($0 ~ /\.sum\(\)/) { sub(/,[ \t]*$/, "", line); print line; exit }
            print line
        }
    ' sabj25/src/main/Main.java
    ${PRINTF} '\\end{ffcode}\n'
} > "${tex}"
