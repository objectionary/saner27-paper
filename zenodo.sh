#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -ex -o pipefail

dir=zenodo

rm -rf "${dir}"

mkdir "${dir}"
cp arXiv.zip "${dir}/paper.zip"

while IFS= read -r f; do
    mkdir -p "${dir}/$(dirname "${f}")"
    cp "${f}" "${dir}/${f}"
done < <(find tables -name '*.csv' -o -name '*.out')

products=(
    "objectionary/hone-maven-plugin:${HONE_VERSION}"
    "objectionary/jeo-maven-plugin:${JEO_VERSION}"
    "objectionary/phino:${PHINO_VERSION}"
    "objectionary/kafka:stable"
)

for ln in "${products[@]}" ; do
    repo=$(echo "${ln}" | cut -f1 -d ':')
    tag=$(echo "${ln}" | cut -f2 -d ':')
    git clone --depth=1 "https://github.com/${repo}" "${dir}/${repo}"
    git "--git-dir=${dir}/${repo}/.git" fetch --tags
    git "--git-dir=${dir}/${repo}/.git" checkout "${tag}"
    rm -rf "${dir:?}/${repo}/.git"
    zip -qr "${dir:?}/${repo}.zip" "${dir:?}/${repo}"/*
    rm -rf "${dir:?}/${repo}"
done

zip -qr "${dir}.zip" "${dir}"/*
