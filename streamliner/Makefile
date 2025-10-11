# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

NUMBERS=1
ITERATIONS=1
WARMUPS=1
JVM=8.0.462-zulu
PACKAGES=java.util java.lang.reflect java.lang.ref java.lang java.util.stream

export NUMBERS

all: out.csv

out/classes: pom.xml
	mvn clean compile

out.csv: out/classes pom.xml
	source ../tables/sdk-use.sh "$(JVM)"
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
	CP=$$(mvn -q exec:exec -Dexec.executable=echo -Dexec.args="%classpath" 2>/dev/null)
	"$${JAVA_HOME}/bin/java" -Dfile.encoding=UTF-8 -classpath "out/asm/:$${CP}" org.openjdk.jmh.Main \
		-rf CSV -rff "out.csv" -r 100ms -w 100ms -wi "$(WARMUPS)" -i "$(ITERATIONS)" \
		"dk.casa.streamliner.jmh.Test.*"

clean:
	mvn clean
	rm -f out.csv
