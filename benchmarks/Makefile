# SPDX-FileCopyrightText: Copyright (c) 2023-2025 Objectionary.com
# SPDX-License-Identifier: MIT

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
SHELL := bash
.PHONY: all clean test

JAVAS=$(wildcard *.java)

all: target/results.csv

target/results.csv: $(JAVAS)
	mvn clean package

clean:
	mvn clean
