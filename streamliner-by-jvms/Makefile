# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

export

SDK=zulu
JVMS=$(shell cat jvms.txt)
OUTS=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).out))
CSVS=$(addsuffix .csv,$(JVMS))

all: table.tex

table.tex: $(CSVS) Makefile ../functions.sh ./make-table.sh
	./make-table.sh $@
	cat $@

.SILENT:
%.csv: $(OUTS) Makefile ../functions.sh ./make-csv.sh
	./make-csv.sh $@
	echo "Generated CSV: $@"

.SILENT:
%.out:
	n=$$(echo "$@" | sed 's/.out//g')
	run=$$(echo "$${n}" | cut -f1 -d'+')
	v=$$(echo "$${n}" | cut -f2 -d'+')
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	echo "n" | sdk install java "$${v}-$(SDK)"
	echo "n" | sdk use java "$${v}-$(SDK)"
	$(MAKE) -C ../streamliner clean out.csv
	cp ../streamliner/out.csv $@

clean:
	mvn clean
	$(MAKE) -C ../streamliner clean
	rm -f ./*.csv ./*.out ./*.hone
	rm -rf target/ benches/
