# SPDX-FileCopyrightText: Copyright (c) 2016-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash

TEXS=$(wildcard tex/*.tex)

.PHONY: all clean test map-loop-by-JVMs

all: paper.pdf

paper.pdf: $(TEXS) bibliography/main.bib map-loop-by-JVMs/table.tex
	latexmk -pdf -latexoption=-interaction=errorstopmode -latexoption=-shell-escape -latexoption=-halt-on-error tex/paper

map-loop-by-JVMs:
	$(MAKE) -C map-loop-by-JVMs

map-loop-by-JVMs/table.tex: map-loop-by-JVMs

clean:
	rm -rf ./*.pdf ./*.dvi ./*.xcp ./*.bbl ./*.blg ./*.out ./*.fls ./*.log ./*.fdb_latexmk ./*.aux ./*.ret ./*.svg ./_eolang ./svg-inkscape
