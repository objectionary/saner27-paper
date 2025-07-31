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
JVM_AFTER=$(shell head -3 jvm.txt | tail -1 | xargs)

all: before.csv after.csv

%.csv:
	source "$$HOME/.sdkman/bin/sdkman-init.sh"
	if [ "$@" == 'before.csv' ]; then
		v=$(JVM_BEFORE)
	else
		v=$(JVM_AFTER)
	fi
	sdk install java "$${v}-$(JVM_SUFFIX)"
	sdk use java "$${v}-$(JVM_SUFFIX)"
	$(MAKE) -C ../streamliner clean out.csv
	cp ../streamliner/out.csv "$@"

clean:
	$(MAKE) -C ../streamliner clean
