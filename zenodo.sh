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

git clone --depth=1 https://github.com/objectionary/kafka "${dir}/kafka"
git "--git-dir=${dir}/kafka/.git" fetch --tags
git "--git-dir=${dir}/kafka/.git" checkout stable
rm -rf "${dir}/kafka/.git"
zip -r "${dir}/kafka.zip" "${dir}"/kafka/*
rm -rf "${dir}/kafka"

zip -r "${dir}.zip" "${dir}"/*
