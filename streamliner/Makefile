# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

export NUMBERS

PACKAGES=java.util java.lang.reflect java.lang.ref java.lang java.util.stream

all: out.csv

out/classes: pom.xml
	mvn clean compile

out.csv: out/classes pom.xml
	source ../tables/sdk-use.sh "$${JVM}"
	opts=()
	for p in $(PACKAGES); do
		opts+=("--add-opens java.base/$${p}=ALL-UNNAMED")
	done
	if java -version 2>&1 | head -1 | grep -qv \"1\.8; then
		export MAVEN_OPTS="$${opts[*]}"
	fi
	# Optimize Java classes, converting streams to loops:
	mvn exec:java -Dexec.mainClass=dk.casa.streamliner.asm.TransformASM
	# Run JMH and collect statistics:
	mvn jmh:benchmark -Djmh.o=out.csv -Djmh.rf=CSF "-Djmh.benchmarks=dk.casa.streamliner.jmh.Test.*" "-Djmh.jvmArgs=-classpath=out/asm/:$${CP}"

clean:
	mvn clean
	rm -f out.csv
