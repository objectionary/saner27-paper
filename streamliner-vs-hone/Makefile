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

OUTS=$(JVM_BEFORE).out $(JVM_AFTER).out
HONES=$(JVM_BEFORE).hone $(JVM_AFTER).hone

HONE_VERSION=0.6.0
JEO_VERSION=0.13.2

all: table.tex

table.tex: join.csv Makefile
	(
		echo "\begin{tabularx}{\linewidth}{X|rr|rr}"
		echo "\toprule"
		echo "Benchmark & \multicolumn{2}{c|}{$(JVM) $(JVM_BEFORE)} & \multicolumn{2}{c}{$(JVM) $(JVM_AFTER)} \\\\"
		echo "  & \streamliner{} & \hone{} & \streamliner{} & \hone{} \\\\"
		echo "\midrule"
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f1 -d,)
			ms1=$$(echo "$${ln}" | cut -f2 -d,)
			opt1=$$(echo "$${ln}" | cut -f3 -d,)
			hopt1=$$(echo "$${ln}" | cut -f4 -d,)
			ms2=$$(echo "$${ln}" | cut -f5 -d,)
			opt2=$$(echo "$${ln}" | cut -f6 -d,)
			hopt2=$$(echo "$${ln}" | cut -f7 -d,)
			printf "  \\\\texttt{%s} & \\\\texttt{%0.3f} & \\\\texttt{%0.3f} & \\\\texttt{%0.3f} & \\\\texttt{%0.3f} \\\\\\\\ \n" "$${bench}" \
				"$$(perl -E "say $${opt1} / $${ms1}")" \
				"$$(perl -E "say $${hopt1} / $${ms1}")" \
				"$$(perl -E "say $${opt2} / $${ms2}")" \
				"$$(perl -E "say $${hopt2} / $${ms2}")"
		done < $<
		echo "\bottomrule"
		echo "\end{tabularx}"
	) > $@
	cat $@

join.csv: before.csv after.csv Makefile
	(
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f1 -d,)
			ms1=$$(echo "$${ln}" | cut -f2 -d,)
			opt1=$$(echo "$${ln}" | cut -f3 -d,)
			hopt1=$$(echo "$${ln}" | cut -f4 -d,)
			ms2=$$(grep "$${bench}," after.csv | cut -f2 -d,)
			opt2=$$(grep "$${bench}," after.csv | cut -f3 -d,)
			hopt2=$$(grep "$${bench}," after.csv | cut -f4 -d,)
			echo "$${bench},$${ms1},$${opt1},$${hopt1},$${ms2},$${opt2},$${hopt2}"
		done < before.csv
	) > $@
	cat $@

$(OUTS): %:
	v=$$(echo "$@" | sed 's/.out//g')
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	sdk install java "$${v}-$(JVM_SUFFIX)"
	sdk use java "$${v}-$(JVM_SUFFIX)"
	$(MAKE) -C ../streamliner clean out.csv
	cp ../streamliner/out.csv $@

$(HONES): %:
	v=$$(echo "$@" | sed 's/.hone//g')
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	sdk install java "$${v}-$(JVM_SUFFIX)"
	sdk use java "$${v}-$(JVM_SUFFIX)"
	rm -rf src
	cp -r ../streamliner/src src
	for d in asm other stream utils; do
		rm -rf src/main/java/dk/casa/streamliner/$${d}
	done
	mvn --batch-mode --errors --fail-fast clean package \
		"-Djvm.version=$$(echo "$${v}" | cut -f1 -d'.')" \
		"-Djeo.version=$(JEO_VERSION)" \
		"-Dhone.version=$(HONE_VERSION)"
	mkdir -p "$$(dirname "$@")"
	cp target/results.csv "$@"

%.csv: $(OUTS) $(HONES) Makefile
	if [ "$@" == 'before.csv' ]; then
		v=$(JVM_BEFORE)
	else
		v=$(JVM_AFTER)
	fi
	(
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f6 -d. | cut -f1 -d'"')
			ms=$$(echo "$${ln}" | cut -f5 -d,)
			opt=$$(grep "TestStreamOpt.$${bench}\"" "$${v}.out" | cut -f5 -d,)
			hopt=$$(grep "TestStreamOpt.$${bench}\"" "$${v}.hone" | cut -f5 -d,)
			echo "$${bench},$${ms},$${opt},$${hopt}"
		done < <(grep -v Benchmark "$${v}.out" | grep -v TestStreamOpt)
	) > $@

clean:
	$(MAKE) -C ../streamliner clean
	rm -f ./*.csv ./*.out ./*.hone
