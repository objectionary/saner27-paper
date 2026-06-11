# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

RUNS=01
ITERATIONS=1
WARMUPS=1

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

HONE_VERSION=0.27.3
JEO_VERSION=0.15.2
PHINO_VERSION=0.0.77

SABJ25_REPO=https://github.com/objectionary/sabj25.git
SOAP26_REPO=https://github.com/objectionary/soap26-paper.git

JVM := $(shell head -1 jvms.txt | awk '{print $$4 "-" $$2}')

BASES=$(foreach run,$(RUNS),bases/$(run)+$(JVM).csv)
STRMS=$(foreach run,$(RUNS),strms/$(run)+$(JVM).csv)
HONES=$(foreach run,$(RUNS),hones/$(run)+$(JVM).csv)

export HONE_VERSION JEO_VERSION PHINO_VERSION ITERATIONS WARMUPS PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: csvs/$(JVM).csv Makefile ../functions.sh ./make-table.sh jvms.txt
	./make-table.sh "$@" >>../../log.txt 2>&1
	n=$$(basename "$@")
	n=$${n%.*}
	COMPACT=1 ./make-table.sh "$${n}-compact.tex" >>../../log.txt 2>&1
	cat "$@"

.SILENT:
csvs/$(JVM).csv: $(BASES) $(STRMS) $(HONES) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh "$@" >>../../log.txt 2>&1
	echo "Created $@"

.SILENT:
$(BASES): %: Makefile ./make-out.sh pom.xml | sabj25
	./make-out.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

.SILENT:
$(STRMS): %: Makefile ./make-strm.sh ./TransformSabj25.java ./streamliner.patch pom.xml | sabj25 soap26-paper
	./make-strm.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

.SILENT:
$(HONES): %: Makefile ./make-hone.sh pom.xml | sabj25
	./make-hone.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

.SILENT:
sabj25:
	git clone --depth=1 "$(SABJ25_REPO)" sabj25
	echo "Cloned $(SABJ25_REPO) into $$(pwd)/sabj25"

.SILENT:
soap26-paper:
	git clone --depth=1 "$(SOAP26_REPO)" soap26-paper
	echo "Cloned $(SOAP26_REPO) into $$(pwd)/soap26-paper"

clean:
	rm -f ./*.tex
	rm -rf target/ src/ bases/ strms/ hones/ csvs/ sabj25/ soap26-paper/
