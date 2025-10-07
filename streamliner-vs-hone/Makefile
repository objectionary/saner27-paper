# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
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

JVMS=$(JVM_BEFORE) $(JVM_AFTER)
OUTS=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).out))
HONES=$(foreach run,$(RUNS),$(foreach jvm,$(JVMS),$(run)+$(jvm).hone))

HONE_VERSION=0.19.0

all: table.tex

.SILENT:
table.tex: join.csv Makefile ../functions.sh
	source ../functions.sh
	(
		echo "\begin{tabularx}{\linewidth}{X|rrrr|rrrr}"
		echo "\toprule"
		echo "Benchmark & \multicolumn{4}{c|}{$(JVM) $(JVM_BEFORE)} & \multicolumn{4}{c}{$(JVM) $(JVM_AFTER)} \\\\"
		echo "  & {\scshape Strm} & \(\pm\)RSD & \hone{} & \(\pm\)RSD & {\scshape Strm} & \(\pm\)RSD & \hone{} & \(\pm\)RSD \\\\"
		echo "\midrule"
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f1 -d,)
			ms1=$$(echo "$${ln}" | cut -f2 -d,)
			ms1_rsd=$$(echo "$${ln}" | cut -f3 -d,)
			opt1=$$(echo "$${ln}" | cut -f4 -d,)
			opt1_rsd=$$(echo "$${ln}" | cut -f5 -d,)
			hopt1=$$(echo "$${ln}" | cut -f6 -d,)
			hopt1_rsd=$$(echo "$${ln}" | cut -f7 -d,)
			ms2=$$(echo "$${ln}" | cut -f8 -d,)
			ms2_rsd=$$(echo "$${ln}" | cut -f9 -d,)
			opt2=$$(echo "$${ln}" | cut -f10 -d,)
			opt2_rsd=$$(echo "$${ln}" | cut -f11 -d,)
			hopt2=$$(echo "$${ln}" | cut -f12 -d,)
			hopt2_rsd=$$(echo "$${ln}" | cut -f13 -d,)
			printf "  \\\\texttt{%s} " "$${bench}"
			if awk "BEGIN {exit !($${ms1} > 0.001)}"; then
				printf "& %s & \\\\texttt{%0.2f\\\\%%} & %s & \\\\texttt{%0.2f\\\\%%}" \
					"$$(ratio "$$(perl -E "say $${opt1} / $${ms1}")")" \
					"$$(perl -E "say ($${opt1_rsd} + $${ms1_rsd})/2")" \
					"$$(ratio "$$(perl -E "say $${hopt1} / $${ms1}")")" \
					"$$(perl -E "say ($${hopt1_rsd} + $${ms1_rsd})/2")"
			else
				printf "& \\\\multicolumn{4}{c}{\\\\(\\\\infty\\\\)}"
			fi
			if awk "BEGIN {exit !($${ms2} > 0.001)}"; then
				printf "& %s & \\\\texttt{%0.2f\\\\%%} & %s & \\\\texttt{%0.2f\\\\%%}" \
					"$$(ratio "$$(perl -E "say $${opt2} / $${ms2}")")" \
					"$$(perl -E "say ($${opt2_rsd} + $${ms2_rsd})/2")" \
					"$$(ratio "$$(perl -E "say $${hopt2} / $${ms2}")")" \
					"$$(perl -E "say ($${hopt2_rsd} + $${ms2_rsd})/2")"
			else
				printf "& \\\\multicolumn{4}{c}{\\\\(\\\\infty\\\\)}"
			fi
			echo "\\\\"
		done < $<
		echo "\bottomrule"
		echo "\end{tabularx}"
	) > $@
	cat $@

.SILENT:
join.csv: before.csv after.csv Makefile
	(
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f1 -d,)
			ms1=$$(echo "$${ln}" | cut -f2 -d,)
			ms1_rsd=$$(echo "$${ln}" | cut -f3 -d,)
			opt1=$$(echo "$${ln}" | cut -f4 -d,)
			opt1_rsd=$$(echo "$${ln}" | cut -f5 -d,)
			hopt1=$$(echo "$${ln}" | cut -f6 -d,)
			hopt1_rsd=$$(echo "$${ln}" | cut -f7 -d,)
			ms2=$$(grep "$${bench}," after.csv | cut -f2 -d,)
			ms2_rsd=$$(grep "$${bench}," after.csv | cut -f3 -d,)
			opt2=$$(grep "$${bench}," after.csv | cut -f4 -d,)
			opt2_rsd=$$(grep "$${bench}," after.csv | cut -f5 -d,)
			hopt2=$$(grep "$${bench}," after.csv | cut -f6 -d,)
			hopt2_rsd=$$(grep "$${bench}," after.csv | cut -f7 -d,)
			echo "$${bench},$${ms1},$${ms1_rsd},$${opt1},$${opt1_rsd},$${hopt1},$${hopt1_rsd},$${ms2},$${ms2_rsd},$${opt2},$${opt2_rsd},$${hopt2},$${hopt2_rsd}"
		done < before.csv
	) > $@
	echo "Created $@"

.SILENT:
%.csv: $(OUTS) $(HONES) Makefile ../functions.sh
	source ../functions.sh
	if [ "$@" == 'before.csv' ]; then
		v=$(JVM_BEFORE)
	else
		v=$(JVM_AFTER)
	fi
	rm -rf "benches/$${v}"
	mkdir -p "benches/$${v}"
	for f in $$(find . -name "*+$${v}.out"); do
		n=$$(basename "$${f}" | sed 's/.out//g')
		while IFS= read -r ln; do
			bench=$$(echo "$${ln}" | cut -f6 -d. | cut -f1 -d'"')
			ms=$$(echo "$${ln}" | cut -f5 -d,)
			opt=$$(grep "TestStreamOpt.$${bench}\"" "$${n}.out" | cut -f5 -d,)
			hopt=$$(grep "TestStreamOpt.$${bench}\"" "$${n}.hone" | cut -f5 -d,)
			echo "$${ms},$${opt},$${hopt}" >> "benches/$${v}/$${bench}.csv"
		done < <(grep -v Benchmark "$${f}" | grep -v TestStreamOpt)
	done
	(
		for f in $$(find "benches/$${v}" -name '*.csv' | sort); do
			ms=()
			opt=()
			hopt=()
			bench=$$(basename "$${f}" | sed 's/.csv//g')
			while IFS= read -r ln; do
				ms+=($$(echo "$${ln}" | cut -f1 -d,))
				opt+=($$(echo "$${ln}" | cut -f2 -d,))
				hopt+=($$(echo "$${ln}" | cut -f3 -d,))
			done < <(cat "$${f}")
			printf '%s,%f,%f,%f,%f,%f,%f\n' "$${bench}" \
				"$$(average "$${ms[@]}")" "$$(rsd "$${ms[@]}")" \
				"$$(average "$${opt[@]}")" "$$(rsd "$${opt[@]}")" \
				"$$(average "$${hopt[@]}")" "$$(rsd "$${hopt[@]}")"
		done
	) > $@
	echo "Created $@"

.SILENT:
$(OUTS): %:
	n=$$(echo "$@" | sed 's/.out//g')
	run=$$(echo "$${n}" | cut -f1 -d'+')
	v=$$(echo "$${n}" | cut -f2 -d'+')
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	echo "n" | sdk install java "$${v}-$(JVM_SUFFIX)"
	echo "n" | sdk use java "$${v}-$(JVM_SUFFIX)"
	$(MAKE) -C ../streamliner clean out.csv
	cp ../streamliner/out.csv $@

.SILENT:
$(HONES): %:
	n=$$(echo "$@" | sed 's/.hone//g')
	run=$$(echo "$${n}" | cut -f1 -d'+')
	v=$$(echo "$${n}" | cut -f2 -d'+')
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	echo "n" | sdk install java "$${v}-$(JVM_SUFFIX)"
	echo "n" | sdk use java "$${v}-$(JVM_SUFFIX)"
	rm -rf src
	cp -r ../streamliner/src src
	for d in asm other stream utils; do
		rm -rf src/main/java/dk/casa/streamliner/$${d}
	done
	mvn --batch-mode --errors --fail-fast clean package \
		"-Djvm.version=$$(echo "$${v}" | cut -f1 -d'.')" \
		"-Dhone.version=$(HONE_VERSION)"
	mkdir -p "$$(dirname "$@")"
	cp target/results.csv "$@"

clean:
	$(MAKE) -C ../streamliner clean
	rm -f ./*.csv ./*.out ./*.hone table.tex
	rm -rf target/ benches/
