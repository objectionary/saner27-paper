# SPDX-FileCopyrightText: Copyright (c) 2023-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

JAVAS=$(wildcard *.java)
JVMS=$(shell cut -f2 -d' ' jvms.txt)
BEFORE=$(addsuffix .csv,$(addprefix before/,$(JVMS)))
AFTER=$(addsuffix .csv,$(addprefix after/,$(JVMS)))
RESULTS=$(BEFORE) $(AFTER)
DIFFS=$(addsuffix .csv,$(addprefix diffs/,$(JVMS)))

all: table.tex

table.tex: $(DIFFS) Makefile
	(
		echo "\begin{tabular}{llrlr}"
		echo "\toprule"
		echo "JVM & Before & Ratio & After & Ratio \\\\"
		echo "\midrule"
		(
			for d in $$(find diffs/ -name '*.csv'); do
				j=$$(basename "$${d}")
				j=$${j%.*}
				jvm=$$(grep "$${j}" jvms.txt | cut -f1 -d' ')
				before_v=$$(grep "$${j}" jvms.txt | cut -f3 -d' ')
				after_v=$$(grep "$${j}" jvms.txt | cut -f4 -d' ')
				loop_before=$$(cut -f1 -d',' $${d})
				map_before=$$(cut -f2 -d',' $${d})
				loop_after=$$(cut -f3 -d',' $${d})
				map_after=$$(cut -f4 -d',' $${d})
				printf "  %s & %s & %0.2f & %s & %0.2f \\\\\\\\ \n" "$${jvm}" \
					"$${before_v}" "$$(perl -E "say $${map_before} / $${loop_before}")" \
					"$${after_v}" "$$(perl -E "say $${map_after} / $${loop_after}")"
			done
		) | sort
		echo "\bottomrule"
		echo "\end{tabular}"
	) > $@
	cat $@

diffs/%.csv: before/%.csv after/%.csv Makefile
	j=$$(basename $@)
	j=$${j%.*}
	mkdir -p "$$(dirname "$@")"
	printf "%s,%f,%f,%f,%f\n" \
		$$(grep '.loop' "before/$${j}.csv" | cut -f5 -d ',') \
		$$(grep '.map' "before/$${j}.csv" | cut -f5 -d ',') \
		$$(grep '.loop' "after/$${j}.csv" | cut -f5 -d ',') \
		$$(grep '.map' "after/$${j}.csv" | cut -f5 -d ',') \
		> "$@"

$(RESULTS): %: $(JAVAS) jvms.txt
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	j=$$(basename $@)
	j=$${j%.*}
	if [[ "$@" =~ before ]]; then
		v=$$(grep "$${j}" jvms.txt | cut -f3 -d' ')
	else
		v=$$(grep "$${j}" jvms.txt | cut -f4 -d' ')
	fi
	echo "Installing $${v}-$${j}..."
	sdk install java "$${v}-$${j}"
	sdk use java "$${v}-$${j}"
	mvn clean package
	mkdir -p "$$(dirname "$@")"
	cp target/results.csv "$@"
	echo "Results saved to $@"

clean:
	mvn clean
	rm -rf before after diffs
