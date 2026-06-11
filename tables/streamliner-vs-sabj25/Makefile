# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

SABJ25_REPO=https://github.com/objectionary/sabj25.git

JVM := $(shell head -1 jvms.txt | awk '{print $$4 "-" $$2}')
STRMSRC := $(shell $(FIND) streamliner/src -type f -name '*.java') streamliner/pom.xml

export PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: strms/$(JVM).methods Makefile ./make-table.sh jvms.txt
	./make-table.sh "$@" >>../../log.txt 2>&1
	cat "$@"

.SILENT:
strms/$(JVM).methods: Makefile ./make-strm.sh $(STRMSRC) pom.xml | sabj25
	./make-strm.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@"

.SILENT:
sabj25:
	git clone --depth=1 "$(SABJ25_REPO)" sabj25
	echo "Cloned $(SABJ25_REPO) into $$(pwd)/sabj25"

clean:
	rm -f ./*.tex
	rm -rf target/ src/ strms/ sabj25/ streamliner/out/
