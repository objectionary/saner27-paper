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

HONE_VERSION=1.0-SNAPSHOT
JEO_VERSION=0.15.2
PHINO_VERSION=0.0.80

JVMS := $(shell head -1 jvms.txt | awk '{print $$4 "-" $$2}')

BASES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),bases/$(run)+$(jvm).csv))
HONES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),hones/$(run)+$(jvm).csv))
CSVS=$(foreach jvm,$(JVMS),csvs/$(jvm).csv)

export HONE_VERSION JEO_VERSION PHINO_VERSION ITERATIONS WARMUPS PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: $(CSVS) Makefile ../functions.sh ./make-table.sh jvms.txt
	./make-table.sh "$@" >>../../log.txt 2>&1
	n=$$(basename "$@")
	n=$${n%.*}
	COMPACT=1 ./make-table.sh "$${n}-compact.tex" >>../../log.txt 2>&1
	cat "$@"

.SILENT:
csvs/%.csv: $(BASES) $(HONES) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh "$@" >>../../log.txt 2>&1
	echo "Created $@"

.SILENT:
$(BASES): %: Makefile ./make-out.sh pom.xml src/main/snippets/Snippets.java
	./make-out.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

.SILENT:
$(HONES): %: Makefile ./make-hone.sh pom.xml src/main/snippets/Snippets.java
	./make-hone.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

clean:
	rm -f ./*.tex
	rm -rf target/ bases/ hones/ csvs/
