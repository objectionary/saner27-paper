#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

dir=.arXiv
zip=arXiv.zip

rm -rf "${dir}"

files=(paper.tex cc-by.pdf lipics-logo-bw.pdf bibliography/main.bib lipics-v2021.cls plainnat-ext.bst)
while IFS= read -r f; do
    files+=( "${f}" )
done < <(find tables/ \( -name 'table.tex' -o -name 'seconds.tex' \) -type f)
for d in tex tikz .env; do
    while IFS= read -r f; do
        files+=( "${f}" )
    done < <(find "${d}/" -name '*.tex' -type f)
done

mkdir "${dir}"
for f in "${files[@]}"; do
    mkdir -p "${dir}/$(dirname "${f}")"
    cp "${f}" "${dir}/${f}"
done

TLROOT=$(kpsewhich -var-value TEXMFDIST)
for p in ffcode href-ul eolang iexec; do
    cp "${TLROOT}/tex/latex/${p}/${p}.sty" "${dir}"
done

cd "${dir}" || exit 1
pdflatex -interaction=nonstopmode -halt-on-error -shell-escape paper.tex
bibtex paper
pdflatex -interaction=nonstopmode -halt-on-error paper.tex
pdflatex -interaction=nonstopmode -halt-on-error paper.tex

rm -rf ./*.aux ./*.bcf ./*.blg ./*.fdb_latexmk ./*.fls ./*.log ./*.run.xml ./*.out ./*.exc ./*.vtc

rm -f "${dir}.zip"
zip -x paper.pdf -qr "../${zip}" ./*
