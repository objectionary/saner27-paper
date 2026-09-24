# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean
.SECONDARY:
.PRECIOUS:

REPO_RUNS=01
REPOS=1

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

HONE_VERSION=0.31.2
JEO_VERSION=0.15.3
PHINO_VERSION=0.0.137

# The JVM, in SDKMAN notation, used to build every repository:
JVM=25.0.3-zulu

SLUGS := $(shell head -$(REPOS) projects.txt | awk '{print $$1}' | $(SED) 's:/:_:g')

RUNCSVS=$(foreach run,$(REPO_RUNS),$(foreach slug,$(SLUGS),runs/$(run)+$(slug).csv))
CSVS=$(foreach slug,$(SLUGS),csvs/$(slug).csv)

export HONE_VERSION JEO_VERSION PHINO_VERSION JVM REPOS PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: $(CSVS) Makefile ../functions.sh ./make-table.sh ./make-quotes.sh projects.txt
	./make-table.sh "$@" >>../../log.txt 2>&1
	n=$$(basename "$@")
	n=$${n%.*}
	COMPACT=1 ./make-table.sh "$${n}-compact.tex" >>../../log.txt 2>&1
	./make-quotes.sh >>../../log.txt 2>&1
	cat "$@"

.SILENT:
csvs/%.csv: $(RUNCSVS) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh "$@" >>../../log.txt 2>&1
	echo "Created $@"

.SILENT:
$(RUNCSVS): %: Makefile ./make-measure.sh ../sdk-use.sh projects.txt
	start=$$SECONDS
	./make-measure.sh "$@" >>../../log.txt 2>&1
	echo "Measured $@ on $(JVM) in $$((SECONDS-start))s"

clean:
	rm -f ./*.tex
	rm -rf csvs/ runs/ target/ work/
