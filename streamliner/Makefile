# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

JAVAS := $(shell find src -name '*.java' -type f)

NUMBERS=1
ITERATIONS=1
WARMUPS=1
JVM=8.0.462-zulu
PACKAGES=java.util java.lang.reflect java.lang.ref java.lang java.util.stream

export NUMBERS

all: out.csv

out/classes: $(JAVAS) pom.xml
	mkdir -p src/main/java/paper
	cp ../tables/Misc.java src/main/java/paper
	mvn compile

out.csv: out/classes $(JAVAS) pom.xml
	source ../tables/sdk-use.sh "$(JVM)"
	opts=()
	for p in $(PACKAGES); do
		opts+=("--add-opens java.base/$${p}=ALL-UNNAMED")
	done
	if java -version 2>&1 | head -1 | grep -qv \"1\.8; then
		export MAVEN_OPTS="$${opts[*]}"
	fi
	mvn exec:java --update-snapshots -Dexec.mainClass=dk.casa.streamliner.asm.TransformASM
	cp -R out/asm/. out/classes
	mvn package --update-snapshots -Dmaven.main.skip "-Dnumbers=$(NUMBERS)" "-Diterations=$(ITERATIONS)" "-Dwarmups=$(WARMUPS)"
	cp out/out.csv "$@"

clean:
	mvn --quiet clean
	rm -f out.csv
