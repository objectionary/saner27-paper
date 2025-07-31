# SPDX-FileCopyrightText: Copyright (c) 2023-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

JVM=$(shell head -1 jvm.txt | xargs)
JVM_SUFFIX=$(shell head -2 jvm.txt | tail -1 | xargs)
JVM_BEFORE=$(shell head -3 jvm.txt | tail -1 | xargs)
JVM_AFTER=$(shell head -4 jvm.txt | tail -1 | xargs)

all: table.tex

table.tex: join.csv Makefile
	(
		echo "\begin{tabular}{l|lr|lr}"
		echo "\toprule"
		echo "Benchmark & $(JVM_BEFORE) & $(JVM_AFTER) \\\\"
		echo "\midrule"
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f1 -d,)
			ms1=$$(echo "$${ln}" | cut -f2 -d,)
			opt1=$$(echo "$${ln}" | cut -f3 -d,)
			ms2=$$(echo "$${ln}" | cut -f4 -d,)
			opt2=$$(echo "$${ln}" | cut -f5 -d,)
			printf "  %s & %0.2f & %0.2f \\\\\\\\ \n" "$${bench}" \
				"$$(perl -E "say $${opt1} / $${ms1}")" \
				"$$(perl -E "say $${opt2} / $${ms2}")"
		done < $<
		echo "\bottomrule"
		echo "\end{tabular}"
	) > $@
	cat $@

join.csv: before.join.csv after.join.csv Makefile
	(
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f1 -d,)
			ms1=$$(echo "$${ln}" | cut -f2 -d,)
			opt1=$$(echo "$${ln}" | cut -f3 -d,)
			ms2=$$(grep "$${bench}," after.join.csv | cut -f2 -d,)
			opt2=$$(grep "$${bench}," after.join.csv | cut -f3 -d,)
			echo "$${bench},$${ms1},$${opt1},$${ms2},$${opt2}"
		done < before.join.csv
	) > $@
	cat $@

%.join.csv: %.csv Makefile
	(
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f6 -d. | cut -f1 -d'"')
			ms=$$(echo "$${ln}" | cut -f5 -d,)
			opt=$$(grep "TestStreamOpt.$${bench}\"" $< | cut -f5 -d,)
			echo "$${bench},$${ms},$${opt}"
		done < <(grep -v Benchmark $< | grep -v TestStreamOpt)
	) > $@
	cat $@

%.csv:
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	if [ "$@" == 'before.csv' ]; then
		v=$(JVM_BEFORE)
	else
		v=$(JVM_AFTER)
	fi
	sdk install java "$${v}-$(JVM_SUFFIX)"
	sdk use java "$${v}-$(JVM_SUFFIX)"
	$(MAKE) -C ../streamliner clean out.csv
	cp ../streamliner/out.csv "$@"

clean:
	$(MAKE) -C ../streamliner clean
	rm ./*.csv

