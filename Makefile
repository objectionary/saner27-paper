# SPDX-FileCopyrightText: Copyright (c) 2016-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash

TEXS=$(wildcard tex/*.tex)

SUBDIRS=map-loop-by-JVMs megamorphic-by-JVMs map-mapMulti-by-JVMs mapMulti-flatMap-by-JVMs
TABLES=$(addsuffix /table.tex,$(SUBDIRS))

.PHONY: all clean test $(SUBDIRS)

all: paper.pdf

paper.pdf: $(TEXS) $(TABLES) bibliography/main.bib
	latexmk -pdf -latexoption=-interaction=errorstopmode -latexoption=-shell-escape -latexoption=-halt-on-error tex/paper

$(SUBDIRS): by-jvms.defs
	$(MAKE) -C $@

%/table.tex: %

clean:
	rm -rf ./*.pdf ./*.dvi ./*.xcp ./*.bbl ./*.blg ./*.out ./*.fls ./*.log ./*.fdb_latexmk ./*.aux ./*.ret ./*.svg ./_eolang ./svg-inkscape
