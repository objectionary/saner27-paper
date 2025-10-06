# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.SECONDARY:

TEXS=$(wildcard tex/*.tex)

SUBDIRS=map-loop-by-JVMs megamorphic-by-JVMs map-mapMulti-by-JVMs mapMulti-flatMap-by-JVMs streamliner-vs-hone streamliner-by-jvms
TABLES=$(addsuffix /table.tex,$(SUBDIRS))

.PHONY: all clean test $(SUBDIRS)

all: env paper.pdf eloquence

env:
	@if [ "$$(uname)" != "Darwin" ]; then \
		echo "Error: This project requires macOS. Current platform: $$(uname)"; \
		exit 1; \
	fi
	sh="$${HOME}/.sdkman/bin/sdkman-init.sh"
	@if [ ! -e "$${sh}" ]; then \
		echo "Error: 'sdk' is not installed. Please install SDKMAN!"; \
		exit 1; \
	fi

paper.pdf: paper.tex $(TEXS) $(TABLES) bibliography/main.bib
	latexmk -pdf -latexoption=-interaction=errorstopmode -latexoption=-shell-escape -latexoption=-halt-on-error paper
	texqc paper

$(SUBDIRS): by-jvms.defs
	$(MAKE) -C $@

%/table.tex: %/Makefile
	$(MAKE) -C "$$(dirname $<)" table.tex

clean:
	rm -rf ./*.pdf ./*.dvi ./*.xcp ./*.bbl ./*.blg ./*.out ./*.fls ./*.log ./*.fdb_latexmk ./*.aux ./*.ret ./*.svg ./_eolang ./svg-inkscape
	for d in $(SUBDIRS); do
		$(MAKE) -C "$${d}" clean
	done

include eloquence/eloquence.defs
