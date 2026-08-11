# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean
.SECONDARY:
.PRECIOUS:

CORPUS=1

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

# The JVM, in SDKMAN notation, whose javap disassembles the library bytecode:
JVM=25.0.3-zulu

SLUGS := $(shell head -$(CORPUS) corpus.txt | $(SED) 's/[.:]/_/g')
SCANS := $(foreach slug,$(SLUGS),scans/01+$(slug).csv)

# Single numbers the paper quotes in prose, each rendered by its own script:
SHARES := sink-free.tex beyond.tex fusibility.tex spread.tex extended.tex chained.tex seeded.tex

export CORPUS JVM PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: $(SCANS) $(SHARES) Makefile ../functions.sh ./make-table.sh rank.awk corpus.txt
	./make-table.sh "$@" >>../../log.txt 2>&1
	n=$$(basename "$@")
	n=$${n%.*}
	COMPACT=1 ./make-table.sh "$${n}-compact.tex" >>../../log.txt 2>&1
	cat "$@"

.SILENT:
$(SHARES): %.tex: $(SCANS) Makefile ../functions.sh ./totals.sh ./make-%.sh corpus.txt seeds.txt
	./make-$*.sh "$@" >>../../log.txt 2>&1
	echo "Share of $*: $$(cat $@)"

.SILENT:
$(SCANS): %: Makefile ./make-scan.sh analyze.awk corpus.txt ../sdk-use.sh
	start=$$SECONDS
	./make-scan.sh "$@" >>../../log.txt 2>&1
	echo "Scanned $@ in $$((SECONDS-start))s"

clean:
	rm -f ./*.tex
	rm -rf scans/ work/
