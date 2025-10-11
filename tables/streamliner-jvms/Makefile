# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

RUNS=01
STREAMLINER_DIR=../../streamliner
SDK=zulu
ITERATIONS=1
WARMUPS=1
NUMBERS=1

VERSIONS := $(shell cat versions.txt)
OUTS := $(foreach run,$(RUNS),$(foreach version,$(VERSIONS),$(run)+$(version).out))
CSVS := $(addsuffix .csv,$(VERSIONS))

export SDK VERSIONS NUMBERS VENDORS ITERATIONS WARMUPS

all: table.tex

table.tex: $(CSVS) Makefile ../functions.sh ./make-table.sh
	./make-table.sh $@
	cat $@

.SILENT:
%.csv: $(OUTS) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh $@
	echo "Generated CSV: $@"

.SILENT:
%.out: $(STREAMLINER_DIR)/Makefile $(STREAMLINER_DIR)/pom.xml
	n=$$(echo "$@" | sed 's/.out//g')
	run=$$(echo "$${n}" | cut -f1 -d'+')
	v=$$(echo "$${n}" | cut -f2 -d'+')
	$(MAKE) -C "$(STREAMLINER_DIR)" clean out.csv -e "JVM=$${v}-$(SDK)"
	cp "$(STREAMLINER_DIR)/out.csv" $@

clean:
	mvn clean
	$(MAKE) -C "$(STREAMLINER_DIR)" clean
	rm -f ./*.csv ./*.out ./*.hone
	rm -rf target/ benches/
