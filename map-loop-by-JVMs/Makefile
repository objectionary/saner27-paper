# SPDX-FileCopyrightText: Copyright (c) 2023-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test
.SECONDARY:
.PRECIOUS:

JAVAS=$(wildcard *.java)
JVMS=$(shell cut -f1 -d' ' jvms.txt)
BEFORE=$(addsuffix .csv,$(addprefix target/before/,$(JVMS)))
AFTER=$(addsuffix .csv,$(addprefix target/after/,$(JVMS)))
RESULTS=$(BEFORE) $(AFTER)
DIFFS=$(addsuffix .csv,$(addprefix target/diffs/,$(JVMS)))

all: $(DIFFS)

target/diffs/%.csv: target/before/%.csv target/after/%.csv
	mkdir -p "$$(dirname "$@")"
	cat $^ > "$@"

$(RESULTS): %:
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	j=$$(basename $@)
	j=$${j%.*}
	if [[ "$@" =~ before ]]; then
		v=$$(grep "$${j}" jvms.txt | cut -f2 -d' ')
	else
		v=$$(grep "$${j}" jvms.txt | cut -f3 -d' ')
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
