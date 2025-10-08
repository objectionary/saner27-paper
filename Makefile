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

all: env paper.pdf eloquence

.SILENT:
env:
	sh="$${HOME}/.sdkman/bin/sdkman-init.sh"
	@if [ ! -e "$${sh}" ]; then \
		echo "Error: 'sdk' is not installed. Please install SDKMAN!"; \
		exit 1; \
	fi

.SILENT:
paper.pdf: paper.tex $(TEXS) $(TIKZ) $(TABLES) bibliography/main.bib env/os.tex env/cores.tex env/ram.tex
	latexmk -pdf -latexoption=-interaction=errorstopmode -latexoption=-shell-escape -latexoption=-halt-on-error paper
	texqc paper

.SILENT:
$(SUBDIRS): by-jvms.defs
	$(MAKE) -e -C $@

.SILENT:
%/table.tex: %/Makefile $(SCRIPTS)
	$(MAKE) -e -C "$$(dirname $<)" table.tex

.SILENT:
env/os.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			printf '%s %s\\endinput' \
				"$$(sw_vers -productName)" \
				"$$(sw_vers -productVersion)"
		elif [ "$$(uname)" == 'Linux' ]; then
			name=$(grep '^NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
			version=$(grep '^VERSION_ID=' /etc/os-release | cut -d= -f2 | tr -d '"')
			printf '%s %s\\endinput' "$${name}" "$${version}"
		else
			echo "Unknown OS, can't get its name"
			exit 1
		fi
	) > $@
	echo "OS: $$(cat $@)"

.SILENT:
env/cores.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			printf '%d\\endinput' "$$(sysctl -n hw.ncpu)"
		elif [ "$$(uname)" == 'Linux' ]; then
			printf '%d\\endinput' "$$(nproc)"
		else
			echo "Unknown OS, can't count cores"
			exit 1
		fi
	) > $@
	echo "Cores: $$(cat $@)"

.SILENT:
env/ram.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			printf '%d\\endinput' "$$(( $$(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))"
		elif [ "$$(uname)" == 'Linux' ]; then
			printf '%d\\endinput' "$$(( $$(grep MemTotal /proc/meminfo | awk '{print $$2}') / 1024 / 1024 ))"
		else
			echo "Unknown OS, can't get memory size"
			exit 1
		fi
	) > $@
	echo "RAM: $$(cat $@)"

.SILENT:
clean:
	rm -rf ./*.pdf ./*.dvi ./*.xcp ./*.bbl ./*.blg ./*.out ./*.fls ./*.log ./*.fdb_latexmk ./*.aux ./*.ret ./*.svg ./_eolang ./svg-inkscape
	for d in $(SUBDIRS); do
		$(MAKE) -C "$${d}" clean
	done

include eloquence/eloquence.defs
