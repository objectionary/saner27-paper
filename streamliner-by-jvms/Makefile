# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

RUNS=01 02 03 04 05 06 07 08 09 10
SDK=zulu
JVMS=$(shell cat jvms.txt)
OUTS=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).out))
CSVS=$(addsuffix .csv,$(JVMS))

all: table.tex

table.tex: $(CSVS) Makefile
	source ../functions.sh
	(
		echo "\begin{tabularx}{\linewidth}{X|rrrrrr}"
		echo "\toprule"
		echo "& \\multicolumn{6}{c}{$(SDK)} \\\\"
		printf "Benchmark "
		for jvm in $(JVMS); do printf " & \\multicolumn{2}{c}{%s} " "$${jvm}"; done
		echo "\\\\"
		echo "\midrule"
		for bench in $$(cut -f1 -d, "$$(head -1 jvms.txt).csv" | sort); do
			printf "  \\\\texttt{%s} " "$${bench}"
			for jvm in $(JVMS); do
				ln=$$(grep "$${bench}," "$${jvm}.csv")
				ms=$$(echo "$${ln}" | cut -f2 -d,)
				ms_rsd=$$(echo "$${ln}" | cut -f3 -d,)
				opt=$$(echo "$${ln}" | cut -f4 -d,)
				opt_rsd=$$(echo "$${ln}" | cut -f5 -d,)
				if awk "BEGIN {exit !($${ms} > 0.001)}"; then
					printf " & %s & \\\\(\\\\pm\\\\)\\\\texttt{%0.2f\\\\%%} " \
						"$$(ratio "$$(perl -E "say $${opt} / $${ms}")")" \
						"$$(perl -E "say ($${opt_rsd} + $${ms_rsd})/2")"
				else
					printf " & \\multicolumn{2}{c}{\\(\\infty\\)} "
				fi
			done
			echo "\\\\"
		done
		echo "\bottomrule"
		echo "\end{tabularx}"
	) > $@
	cat $@

.SILENT:
%.csv: $(OUTS) Makefile
	source ../functions.sh
	v=$$(echo "$@" | sed 's/.csv//g')
	rm -rf "benches/$${v}"
	mkdir -p "benches/$${v}"
	for f in $$(find . -name "*+$${v}.out"); do
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f6 -d. | cut -f1 -d'"')
			ms=$$(echo "$${ln}" | cut -f5 -d,)
			opt=$$(grep "TestStreamOpt.$${bench}\"" "$<" | cut -f5 -d,)
			echo "$${ms},$${opt}" >> "benches/$${v}/$${bench}.csv"
		done < <(grep -v Benchmark "$${f}" | grep -v TestStreamOpt)
	done
	(
		for f in $$(find "benches/$${v}" -name '*.csv'); do
			ms=()
			opt=()
			bench=$$(basename "$${f}" | sed 's/.csv//g')
			while IFS= read -r ln; do
				ms+=($$(echo "$${ln}" | cut -f1 -d,))
				opt+=($$(echo "$${ln}" | cut -f2 -d,))
			done < <(cat "$${f}")
			printf '%s,%f,%f,%f,%f\n' "$${bench}" \
				"$$(average "$${ms[@]}")" "$$(rsd "$${ms[@]}")" \
				"$$(average "$${opt[@]}")" "$$(rsd "$${opt[@]}")"
		done
	) > $@
	echo "Generated CSV: $@"

.SILENT:
%.out:
	n=$$(echo "$@" | sed 's/.out//g')
	run=$$(echo "$${n}" | cut -f1 -d'+')
	v=$$(echo "$${n}" | cut -f2 -d'+')
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	sdk install java "$${v}-$(SDK)"
	sdk use java "$${v}-$(SDK)"
	$(MAKE) -C ../streamliner clean out.csv
	cp ../streamliner/out.csv $@

clean:
	mvn clean
	$(MAKE) -C ../streamliner clean
	rm -f ./*.csv ./*.out ./*.hone
	rm -rf target/ benches/
