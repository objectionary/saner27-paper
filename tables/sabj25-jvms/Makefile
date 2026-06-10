# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test snippets
.SECONDARY:
.PRECIOUS:

RUNS=01
ITERATIONS=1
WARMUPS=1
VENDORS=1

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

HONE_VERSION=1.0-SNAPSHOT
JEO_VERSION=0.15.1
PHINO_VERSION=0.0.77

SABJ25_REPO=https://github.com/objectionary/sabj25.git

JVMS := $(shell head -$(VENDORS) jvms.txt | awk '{print $$4 "-" $$2}')
BENCHES=scalar longlar stateless stateful megamorphic

BASES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),bases/$(run)+$(jvm).csv))
HONES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),hones/$(run)+$(jvm).csv))
CSVS=$(foreach jvm,$(JVMS),csvs/$(jvm).csv)
SNIPPETS=$(foreach bench,$(BENCHES),main/$(bench).tex)

export HONE_VERSION JEO_VERSION PHINO_VERSION ITERATIONS WARMUPS VENDORS PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: $(CSVS) $(SNIPPETS) Makefile ../functions.sh ./make-table.sh jvms.txt
	./make-table.sh "$@" >>../../log.txt 2>&1
	n=$$(basename "$@")
	n=$${n%.*}
	COMPACT=1 ./make-table.sh "$${n}-compact.tex" >>../../log.txt 2>&1
	cat "$@"

snippets: $(SNIPPETS)

.SILENT:
main/%.tex: Makefile ./make-snippet.sh | sabj25
	./make-snippet.sh "$@" >>../../log.txt 2>&1
	echo "Extracted $@ from sabj25/src/main/Main.java"

.SILENT:
csvs/%.csv: $(BASES) $(HONES) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh "$@" >>../../log.txt 2>&1
	echo "Created $@"

.SILENT:
$(BASES): %: Makefile ./make-out.sh pom.xml | sabj25
	./make-out.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

.SILENT:
$(HONES): %: Makefile ./make-hone.sh pom.xml | sabj25
	./make-hone.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

.SILENT:
sabj25:
	git clone --depth=1 "$(SABJ25_REPO)" sabj25
	echo "Cloned $(SABJ25_REPO) into $$(pwd)/sabj25"

clean:
	rm -f ./*.tex
	rm -rf target/ src/ bases/ hones/ csvs/ main/ sabj25/
