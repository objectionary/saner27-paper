# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean

# The matrix has no knob. Every cell is a question the rule set answers the
# same way on every machine, so there is nothing to sample and nothing to
# repeat: a partial matrix would answer RQ1 for part of the Stream API, which
# is the claim this table exists to stop the paper from making.

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

HONE_VERSION=0.29.5
JEO_VERSION=0.15.3
PHINO_VERSION=0.0.133

# The JVM, in SDKMAN notation, that compiles and runs every probe:
JVM=25.0.3-zulu

export HONE_VERSION JEO_VERSION PHINO_VERSION JVM PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: runs/all.csv Makefile ../functions.sh ./make-table.sh ./make-quotes.sh
	./make-table.sh "$@" >>../../log.txt 2>&1
	./make-quotes.sh >>../../log.txt 2>&1
	cat "$@"

.SILENT:
runs/all.csv: javas/all.cells Makefile ../functions.sh ./make-run.sh verdicts.awk pom.xml
	start=$$SECONDS
	./make-run.sh "$@" >>../../log.txt 2>&1
	echo "Probed the matrix in $$((SECONDS-start))s"

.SILENT:
javas/all.cells: Makefile ./make-java.sh ./probes.pl
	./make-java.sh "$@" >>../../log.txt 2>&1
	echo "Generated $$($(GREP) -c . $@) probes"

clean:
	rm -f ./*.tex
	rm -rf target/ src/ javas/ runs/ outs/
