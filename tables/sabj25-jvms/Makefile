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
FORKS=1
VENDORS=1
NUMBERS=1

PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
FIND := $(shell which gfind 2>/dev/null || echo find)
GREP := $(shell which ggrep 2>/dev/null || echo grep)
SED := $(shell which gsed 2>/dev/null || echo sed)

HONE_VERSION=0.29.5
JEO_VERSION=0.15.3
PHINO_VERSION=0.0.133

SABJ25_REPO=https://github.com/objectionary/sabj25.git
SABJ25_VERSION=5e3c7e1daf23395eaa89c1cbf1c63545efeb6f6e

JVMS := $(shell head -$(VENDORS) jvms.txt | awk '{print $$4 "-" $$2}')

BASES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),bases/$(run)+$(jvm).csv))
HONES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),hones/$(run)+$(jvm).csv))
CSVS=$(foreach jvm,$(JVMS),csvs/$(jvm).csv)

export HONE_VERSION JEO_VERSION PHINO_VERSION ITERATIONS WARMUPS FORKS VENDORS NUMBERS PRINTF FIND GREP SED

all: table.tex

.SILENT:
table.tex: $(CSVS) Makefile ../functions.sh ./make-table.sh ./make-quotes.sh ./make-inlining.sh ./ratios.sh jvms.txt
	./make-table.sh "$@" >>../../log.txt 2>&1
	n=$$(basename "$@")
	n=$${n%.*}
	COMPACT=1 ./make-table.sh "$${n}-compact.tex" >>../../log.txt 2>&1
	./make-quotes.sh >>../../log.txt 2>&1
	./make-inlining.sh >>../../log.txt 2>&1
	cat "$@"

.SILENT:
csvs/%.csv: $(BASES) $(HONES) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh "$@" >>../../log.txt 2>&1
	echo "Created $@"

.SILENT:
$(BASES): %: Makefile ./make-out.sh ./ratios.sh pom.xml | sabj25/.version-$(SABJ25_VERSION)
	start=$$SECONDS
	./make-out.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ in $$((SECONDS-start))s with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

.SILENT:
$(HONES): %: Makefile ./make-hone.sh ./ratios.sh pom.xml | sabj25/.version-$(SABJ25_VERSION)
	start=$$SECONDS
	./make-hone.sh "$@" >>../../log.txt 2>&1
	echo "Generated $@ in $$((SECONDS-start))s with iterations=$(ITERATIONS), warmups=$(WARMUPS)"

# The marker inside the clone is named after the commit the clone holds, so
# that raising SABJ25_VERSION reaches machines that already measured once. A
# bare "sabj25" directory as an order-only prerequisite is only ever built when
# absent, so every such machine went on measuring the benchmarks it first
# cloned and never saw an upstream fix.
.SILENT:
sabj25/.version-$(SABJ25_VERSION):
	rm -rf sabj25
	git init --quiet sabj25
	git -C sabj25 remote add origin "$(SABJ25_REPO)"
	git -C sabj25 fetch --quiet --depth=1 origin "$(SABJ25_VERSION)"
	git -C sabj25 checkout --quiet FETCH_HEAD
	touch "$@"
	echo "Cloned $(SABJ25_REPO) at $(SABJ25_VERSION) into $$(pwd)/sabj25"

clean:
	rm -f ./*.tex
	rm -rf target/ src/ bases/ hones/ bases-cold/ hones-cold/ bases-int/ hones-int/ bases-tuned/ hones-tuned/ bases-inlining/ hones-inlining/ csvs/ main/ sabj25/
