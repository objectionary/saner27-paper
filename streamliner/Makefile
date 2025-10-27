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

export NUMBERS ITERATIONS WARMUPS JVM

all: out.csv

.SILENT:
out/classes: $(JAVAS) pom.xml
	mkdir -p src/main/java/paper
	cp ../tables/Misc.java src/main/java/paper
	mvn --quiet compile >>log.txt 2>&1

.SILENT:
out.csv: out/classes $(JAVAS) pom.xml ./make-out.sh
	./make-out.sh $@ >>log.txt 2>&1

.SILENT:
clean:
	mvn --quiet clean
	rm -f out.csv
	rm -f log.txt
