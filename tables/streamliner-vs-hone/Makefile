# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

export

STREAMLINER_DIR=../../streamliner

JVM=$(shell head -1 jvm.txt | xargs)
JVM_SUFFIX=$(shell head -2 jvm.txt | tail -1 | xargs)
JVM_BEFORE=$(shell head -3 jvm.txt | tail -1 | xargs)
JVM_AFTER=$(shell head -4 jvm.txt | tail -1 | xargs)

JVMS=$(JVM_BEFORE) $(JVM_AFTER)
OUTS=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).out))
HONES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).hone))

HONE_VERSION=0.20.2

all: table.tex

.SILENT:
table.tex: join.csv Makefile ../functions.sh ./make-table.sh
	./make-table.sh "$@"
	cat $@

.SILENT:
join.csv: before.csv after.csv Makefile ./make-join.sh
	./make-join.sh "$@"
	echo "Created $@"

.SILENT:
%.csv: $(OUTS) $(HONES) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh "$@"
	echo "Created $@"

.SILENT:
$(OUTS): %: Makefile
	n=$$(echo "$@" | sed 's/.out//g')
	run=$$(echo "$${n}" | cut -f1 -d'+')
	v=$$(echo "$${n}" | cut -f2 -d'+')
	source ../sdk-use.sh "$${v}-$(JVM_SUFFIX)"
	$(MAKE) -C "$${STREAMLINER_DIR}" clean out.csv
	cp "$${STREAMLINER_DIR}/out.csv" $@

.SILENT:
$(HONES): %: Makefile
	n=$$(echo "$@" | sed 's/.hone//g')
	run=$$(echo "$${n}" | cut -f1 -d'+')
	v=$$(echo "$${n}" | cut -f2 -d'+')
	source ../sdk-use.sh "$${v}-$(JVM_SUFFIX)"
	rm -rf src
	cp -r "$${STREAMLINER_DIR}/src" src
	for d in asm other stream utils; do
		rm -rf src/main/java/dk/casa/streamliner/$${d}
	done
	mvn --batch-mode --errors --fail-fast clean package \
		"-Djvm.version=$$(echo "$${v}" | cut -f1 -d'.')" \
		"-Dhone.version=$(HONE_VERSION)"
	mkdir -p "$$(dirname "$@")"
	cp target/results.csv "$@"

clean:
	$(MAKE) -C "$${STREAMLINER_DIR}" clean
	rm -f ./*.csv ./*.out ./*.hone table.tex
	rm -rf target/ benches/
