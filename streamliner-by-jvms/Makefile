# SPDX-FileCopyrightText: Copyright (c) 2023-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

SDK=zulu
JVMS=$(shell cat jvms.txt)
OUTS=$(addsuffix .out,$(JVMS))
CSVS=$(addsuffix .csv,$(JVMS))

all: table.tex

table.tex: $(CSVS) Makefile
	(
		echo "\begin{tabularx}{\linewidth}{X|rrr}"
		echo "\toprule"
		echo "& \\multicolumn{3}{c}{$(SDK)} \\\\"
		printf "Benchmark "
		for jvm in $(JVMS); do printf " & %s " "$${jvm}"; done
		echo "\\\\"
		echo "\midrule"
		for bench in $$(cut -f1 -d, "$$(head -1 jvms.txt).csv"); do
			printf "  \\\\texttt{%s()} " "$${bench}"
			for jvm in $(JVMS); do
				ln=$$(grep "$${bench}," "$${jvm}.csv")
				ms=$$(echo "$${ln}" | cut -f2 -d,)
				opt=$$(echo "$${ln}" | cut -f3 -d,)
				printf " & \\\\texttt{%0.3f} " "$$(perl -E "say $${opt} / $${ms}")"
			done
		echo "\\\\"
		done
		echo "\bottomrule"
		echo "\end{tabularx}"
	) > $@
	cat $@

%.out:
	v=$$(echo "$@" | sed 's/.out//g')
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	sdk install java "$${v}-$(SDK)"
	sdk use java "$${v}-$(SDK)"
	$(MAKE) -C ../streamliner clean out.csv
	cp ../streamliner/out.csv $@

%.csv: %.out Makefile
	(
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f6 -d. | cut -f1 -d'"')
			ms=$$(echo "$${ln}" | cut -f5 -d,)
			opt=$$(grep "TestStreamOpt.$${bench}\"" "$<" | cut -f5 -d,)
			echo "$${bench},$${ms},$${opt}"
		done < <(grep -v Benchmark "$<" | grep -v TestStreamOpt)
	) > $@

clean:
	mvn clean
	$(MAKE) -C ../streamliner clean
	rm -f ./*.csv ./*.out ./*.hone
