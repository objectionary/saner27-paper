# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.SECONDARY:

TEXS=$(wildcard tex/*.tex)
TIKZ=$(wildcard tikz/*.tex)
SCRIPTS=$(wildcard **/*.sh)

RUNS=01 02 03 04 05 06 07 08 09 10

SUBDIRS=map-loop-by-JVMs megamorphic-by-JVMs map-mapMulti-by-JVMs mapMulti-flatMap-by-JVMs streamliner-vs-hone streamliner-by-jvms
TABLES=$(addsuffix /table.tex,$(SUBDIRS))

export

.PHONY: all env clean test $(SUBDIRS)

all: env env/os.tex env/cores.tex env/ram.tex paper.pdf eloquence

.SILENT:
env/os.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			printf '%s %s %s' \
				"$$(sw_vers -productName)" \
				"$$(sw_vers -productVersion)" \
				"$$(sw_vers -buildVersion)"
		elif [ "$$(uname)" == 'Linux' ]; then
			name=$(grep '^NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
			version=$(grep '^VERSION_ID=' /etc/os-release | cut -d= -f2 | tr -d '"')
			printf '%s %s' "$${name}" "$${version}"
		else
			echo "Unknown OS, can't get its name"
			exit 1
		fi
	) > $@

.SILENT:
env/cores.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			sysctl -n hw.ncpu
		elif [ "$$(uname)" == 'Linux' ]; then
			nproc
		else
			echo "Unknown OS, can't count cores"
			exit 1
		fi
	) > $@

.SILENT:
env/ram.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			printf '%d' "$$(( $$(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))"
		elif [ "$$(uname)" == 'Linux' ]; then
			printf '%d' "$$(( $$(grep MemTotal /proc/meminfo | awk '{print $$2}') / 1024 / 1024 ))"
		else
			echo "Unknown OS, can't get memory size"
			exit 1
		fi
	) > $@

.SILENT:
env:
	sh="$${HOME}/.sdkman/bin/sdkman-init.sh"
	@if [ ! -e "$${sh}" ]; then \
		echo "Error: 'sdk' is not installed. Please install SDKMAN!"; \
		exit 1; \
	fi

.SILENT:
paper.pdf: paper.tex $(TEXS) $(TIKZ) $(TABLES) bibliography/main.bib
	latexmk -pdf -latexoption=-interaction=errorstopmode -latexoption=-shell-escape -latexoption=-halt-on-error paper
	texqc paper

.SILENT:
$(SUBDIRS): by-jvms.defs
	$(MAKE) -e -C $@

.SILENT:
%/table.tex: %/Makefile $(SCRIPTS)
	$(MAKE) -e -C "$$(dirname $<)" table.tex

.SILENT:
clean:
	rm -rf ./*.pdf ./*.dvi ./*.xcp ./*.bbl ./*.blg ./*.out ./*.fls ./*.log ./*.fdb_latexmk ./*.aux ./*.ret ./*.svg ./_eolang ./svg-inkscape
	for d in $(SUBDIRS); do
		$(MAKE) -C "$${d}" clean
	done

include eloquence/eloquence.defs
