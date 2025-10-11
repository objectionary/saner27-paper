# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

RUNS=01
HONE_VERSION=0.20.2
STREAMLINER_DIR=../../streamliner
ITERATIONS=1
WARMUPS=1

JVM := $(shell head -1 jvm.txt | xargs)
JVM_SUFFIX := $(shell head -2 jvm.txt | tail -1 | xargs)
JVM_BEFORE := $(shell head -3 jvm.txt | tail -1 | xargs)
JVM_AFTER := $(shell head -4 jvm.txt | tail -1 | xargs)

JVMS := $(JVM_BEFORE) $(JVM_AFTER)
OUTS := $(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).out))
HONES := $(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).hone))

export JVM JVM_BEFORE JVM_AFTER STREAMLINER_DIR JVM_SUFFIX HONE_VERSION NUMBERS VENDORS ITERATIONS WARMUPS

all: table.tex

.SILENT:
table.tex: join.csv Makefile ../functions.sh ./make-table.sh
	./make-table.sh "$@"
	cat "$@"

.SILENT:
join.csv: before.csv after.csv Makefile ./make-join.sh
	./make-join.sh "$@"
	echo "Created $@"

.SILENT:
%.csv: $(OUTS) $(HONES) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh "$@"
	echo "Created $@"

.SILENT:
$(OUTS): %: Makefile ./make-out.sh
	./make-out.sh "$@"
	echo "Created $@"

.SILENT:
$(HONES): %: Makefile ./make-hone.sh
	./make-hone.sh "$@"
	echo "Created $@"

clean:
	$(MAKE) -C "$${STREAMLINER_DIR}" clean
	rm -f ./*.csv ./*.out ./*.hone table.tex
	rm -rf target/ benches/
