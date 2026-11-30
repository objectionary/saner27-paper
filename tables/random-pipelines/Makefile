# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean
# No ".SECONDARY" here: with no prerequisites it marks every target
# intermediate, and a missing intermediate prerequisite does not force a
# rebuild, which would leave the table of a smaller run in place after the
# pipeline count is raised.

RUNS=01
PIPELINES=1

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

HONE_VERSION=0.32.0
JEO_VERSION=0.15.3
PHINO_VERSION=0.0.140

# The JVM, in SDKMAN notation, that compiles and runs every random program:
JVM=25.0.3-zulu

# The pipeline count is part of every name, so that raising it generates new
# programs instead of reusing the smaller ones already measured:
OPSES=$(foreach run,$(RUNS),javas/$(run)+$(PIPELINES).ops)
CSVS=$(foreach run,$(RUNS),runs/$(run)+$(PIPELINES).csv)

export RUNS HONE_VERSION JEO_VERSION PHINO_VERSION JVM PIPELINES PRINTF FIND GREP SED

# A stamp that changes only when RUNS does, so that selecting fewer runs
# regenerates the reports from the cached measurements:
.PHONY: force
.runs: force
	echo "$(RUNS) $(PIPELINES)" | cmp -s - "$@" || echo "$(RUNS) $(PIPELINES)" > "$@"

all: table.tex

.SILENT:
table.tex: $(CSVS) .runs Makefile ../functions.sh ./make-table.sh ./make-quotes.sh ./pipelines.pl
	./make-table.sh "$@" >>../../log.txt 2>&1
	./make-quotes.sh >>../../log.txt 2>&1
	cat "$@"

.SILENT:
$(CSVS): runs/%.csv: javas/%.ops Makefile ../functions.sh ./make-run.sh pom.xml
	start=$$SECONDS
	./make-run.sh "$@" >>../../log.txt 2>&1
	echo "Compared $@ in $$((SECONDS-start))s: $$(cat $@)"

.SILENT:
$(OPSES): javas/%.ops: Makefile ./make-java.sh ./pipelines.pl
	./make-java.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ with pipelines=$(PIPELINES)"

clean:
	rm -f ./*.tex .runs
	rm -rf target/ src/ javas/ runs/ outs/
