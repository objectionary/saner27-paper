# SPDX-FileCopyrightText: Copyright (c) 2016-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash

TEXS=$(wildcard tex/*.tex)

SUBDIRS=map-loop-by-JVMs megamorphic-by-JVMs

.PHONY: all clean test map-loop-by-JVMs megamorphic-by-JVMs

all: paper.pdf

paper.pdf: $(TEXS) bibliography/main.bib map-loop-by-JVMs/table.tex megamorphic-by-JVMs/table.tex
	latexmk -pdf -latexoption=-interaction=errorstopmode -latexoption=-shell-escape -latexoption=-halt-on-error tex/paper

$(SUBDIRS): by-jvms.defs
	$(MAKE) -C $@

%/table.tex: %

clean:
	rm -rf ./*.pdf ./*.dvi ./*.xcp ./*.bbl ./*.blg ./*.out ./*.fls ./*.log ./*.fdb_latexmk ./*.aux ./*.ret ./*.svg ./_eolang ./svg-inkscape
