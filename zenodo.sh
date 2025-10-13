#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -ex -o pipefail

dir=zenodo

rm -rf "${dir}"

mkdir "${dir}"

function log {
    printf '%s\n\n' "$@" >> "${dir}/README.txt"
}

log "This directory contains all files related to the paper."

cp arXiv.zip "${dir}/paper.zip"
log "The arXiv.zip contains LaTeX sources of the paper."

while IFS= read -r f; do
    mkdir -p "${dir}/$(dirname "${f}")"
    cp "${f}" "${dir}/${f}"
done < <(find tables -name '*.csv' -o -name '*.out')
log "The tables/ directory contains raw data collected by the JMH."

products=(
    "objectionary/hone-maven-plugin:${HONE_VERSION}"
    "objectionary/jeo-maven-plugin:${JEO_VERSION}"
    "objectionary/phino:${PHINO_VERSION}"
    "objectionary/kafka:stable"
)

for ln in "${products[@]}" ; do
    repo=$(echo "${ln}" | cut -f1 -d ':')
    tag=$(echo "${ln}" | cut -f2 -d ':')
    d=$(echo "${repo}" | cut -f2 -d '/')
    git clone --depth=1 "https://github.com/${repo}" "${dir}/${d}"
    git "--git-dir=${dir}/${d}/.git" "--work-tree=${dir}/${d}" fetch --tags
    git "--git-dir=${dir}/${d}/.git" "--work-tree=${dir}/${d}" checkout "${tag}"
    rm -rf "${dir:?}/${d}/.git"
    cd "${dir}/${d}" && zip -qr "../${d}.zip" ./* && cd ../..
    rm -rf "${dir:?}/${d}"
    log "The ${d}/ directory contains source code of the ${repo} GitHub repository (tag '${tag}')."
done

rm -f "${dir}.zip"
cd "${dir}" && zip -qr "../${dir}.zip" ./* && cd ..
