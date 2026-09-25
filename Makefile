# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

ifeq ($(firstword $(MAKE_VERSION)),4.0)
  $(error You need GNU make 4.0 or higher, now it's $(MAKE_VERSION))
endif

MAKEFLAGS += --no-print-directory

SHELL := $(shell env bash -c 'command -v bash')

.ONESHELL:
.SHELLFLAGS := -e -o pipefail -c
.SECONDARY:

# Local override for $(PRINTF)
# Then use $(PRINTF) instead of $(PRINTF).
# More info right here:
# https://github.com/objectionary/hone-paper/issues/59
PRINTF := $(shell which gprintf 2>/dev/null || echo printf)
# Local override for GNU find on macOS
FIND := $(shell which gfind 2>/dev/null || echo find)
# Local override for GNU grep on macOS
GREP := $(shell which ggrep 2>/dev/null || echo grep)
# Local override for GNU sed on macOS
SED := $(shell which gsed 2>/dev/null || echo sed)
# Local override for GNU timeout on macOS
TIMEOUT := $(shell which gtimeout 2>/dev/null || echo timeout)

TEXS := $(wildcard tex/*.tex)
TIKZ := $(wildcard tikz/*.tex)
SCRIPTS:= $(shell $(FIND) . -name '*.sh' -type f)

HONE_VERSION=0.31.2
JEO_VERSION=0.15.3
PHINO_VERSION=0.0.140
SABJ25_VERSION=5e3c7e1daf23395eaa89c1cbf1c63545efeb6f6e

# How many million items to keep in test arrays:
NUMBERS=1
# How many times to repeat the tests (to show RSD):
REPEAT=1
# How many JVMs to test:
VENDORS=1
# How many open source repositories to pass through Hone:
REPOS=1
# How many times to run the test suite of each of those repositories, which
# decides the "Ratio" and "Green" columns of their table alone. Without a knob
# of its own a suite would run REPEAT times, each run costing minutes, while
# everything else that table shows is the same in every run:
REPO_REPEAT=1
# How many JMH iterations:
ITERATIONS=1
# How many JMH warmup iterations:
WARMUPS=1
# How many forks for the cold (SingleShotTime, no-warmup) measurement:
FORKS=1
# How many forks for the warm (AverageTime, tuned) measurement, which is the
# regime the main claim rests on and the one a noisy just-in-time compiler
# scatters most. Without a knob of its own the warm run would take the two
# forks the cloned harness annotates, and the only way to widen it would be
# REPEAT, which re-measures every other regime and every other table too:
WARM_FORKS=1
# How many milliseconds each JMH warmup and measurement iteration lasts, which
# is no knob that "ultimate" raises, but is held here so that the harness and
# the paper, which quotes it, read the same number:
SLICE=100
# How many library JARs to scan for the stream-operation frequency study:
CORPUS=1
# How many random pipelines each program of the differential experiment holds:
PIPELINES=1
# Set it to "true" in order to see duplicate vendors in tables
DUP_VENDORS=false

# Skip recalculation of TeX tables, use existing files
BYPASS=false

SUBDIRS := $(shell $(FIND) tables -maxdepth 1 -mindepth 1 -type d)
TABLES := $(addsuffix /table.tex,$(SUBDIRS))

STAMP=.stamp_$(NUMBERS)_$(REPEAT)_$(VENDORS)_$(ITERATIONS)_$(WARMUPS)_$(REPOS)_$(REPO_REPEAT)_$(FORKS)_$(WARM_FORKS)_$(SLICE)_$(CORPUS)_$(PIPELINES)_$(HONE_VERSION)_$(JEO_VERSION)_$(PHINO_VERSION)_$(SABJ25_VERSION)
# The three tool versions are in the stamp because they decide what bytecode we
# measure: without them a version bump would relabel the previous version's
# numbers instead of re-measuring, and the paper would quote one version while
# showing another. The benchmark commit is there for the same reason, since it
# decides what source that bytecode comes from.
# A knob change renames the stamp, and the tables and the _env files must then
# look older than it. Waiting for the $(STAMP) rule to touch it is not enough,
# since ".SECONDARY" above marks every target intermediate and a missing
# intermediate prerequisite does not force a rebuild, so the stamp of the
# current knobs is created here, while the makefile is read, and the stamps of
# the knobs we no longer use are dropped:
STAMPED := $(shell test -e $(STAMP) || { rm -f .stamp_*; touch $(STAMP); })
RUNS=$(foreach n,$(shell seq -f "%02g" 1 $(REPEAT)),$(n))
REPO_RUNS=$(foreach n,$(shell seq -f "%02g" 1 $(REPO_REPEAT)),$(n))

export RUNS REPO_RUNS NUMBERS VENDORS REPOS ITERATIONS WARMUPS FORKS WARM_FORKS SLICE CORPUS PIPELINES HONE_VERSION JEO_VERSION PHINO_VERSION SABJ25_VERSION DUP_VENDORS PRINTF FIND GREP SED

.PHONY: all env env-docker clean test create-fake-tables texqc ultimate claims docker push

all: env paper.pdf arXiv.zip zenodo.zip texqc premises

ultimate:
	start=$$(date '+%s.%N')
	$(MAKE) paper.pdf NUMBERS=100 VENDORS=3 REPOS=10 REPO_REPEAT=4 ITERATIONS=8 WARMUPS=8 REPEAT=8 FORKS=10 WARM_FORKS=8 CORPUS=500 PIPELINES=50
	$(MAKE) claims VENDORS=3
	sec=$$(perl -E "say int($$(date '+%s.%N') - $${start})")
	$(PRINTF) '🍒 The ultimate set of experiments was done in %ds\n' "$${sec}"

# Each table that carries a claim checks it, in a subshell of its own, since
# ".ONESHELL" above would otherwise leave the second check looking for its
# directory inside the first one.
claims: tables/sabj25-jvms/check-claims.sh tables/sabj25-jvms/ratios.sh tables/oss-repos/check-claims.sh
	( cd tables/sabj25-jvms && ./check-claims.sh )
	( cd tables/oss-repos && ./check-claims.sh )

docker: env-docker .image.txt
	img=$$(cat .image.txt)
	# The Maven cache lives in a named volume rather than in the container,
	# because a cold cache downloads the whole dependency tree of every harness
	# again, and one truncated jar out of hundreds fails the experiment hours
	# into it. A Docker volume is used instead of the host's own "~/.m2", so
	# that a container running as root cannot leave root-owned files there:
	# The container builds the Zenodo archive and not merely the PDF, since the
	# machine that runs the experiment is usually not the machine that reads the
	# paper: one file then carries the rendered paper, its sources, and the raw
	# data off that machine, and it is the file Zenodo is fed. "BYPASS" travels
	# with the knobs, because a run that is already measured has to be packaged
	# again without spending another day measuring it:
	docker run --platform linux/x86_64 --rm -v $$(pwd):/hn -v hone-paper-m2:/root/.m2 "$${img}" make zenodo.zip BYPASS=$(BYPASS) REPEAT=$(REPEAT) NUMBERS=$(NUMBERS) VENDORS=$(VENDORS) REPOS=$(REPOS) REPO_REPEAT=$(REPO_REPEAT) ITERATIONS=$(ITERATIONS) WARMUPS=$(WARMUPS) FORKS=$(FORKS) WARM_FORKS=$(WARM_FORKS) CORPUS=$(CORPUS) PIPELINES=$(PIPELINES)

Dockerfile: docker/generate-dockerfile.sh docker/Dockerfile.template Makefile
	./docker/generate-dockerfile.sh $@

.image.txt: Dockerfile
	docker pull --platform=linux/x86_64 yegor256/hone-paper || echo 'Failed to pull Docker image'
	# The pulled image is only a cache: BuildKit reads layers out of it when it
	# carries an inline cache manifest, which the "--build-arg" below is what
	# puts there. Without both flags the pull downloads gigabytes and the build
	# then ignores every one of them:
	opts=('--cache-from=yegor256/hone-paper' '--build-arg=BUILDKIT_INLINE_CACHE=1')
	if [ "$$(uname)" == 'Darwin' ]; then
		opts+=('--platform=linux/x86_64')
	fi
	docker build --progress=plain -t hone-paper "$${opts[@]}" --load "$$(pwd)"
	docker build -t hone-paper "$${opts[@]}" -q "$$(pwd)" > "$@"
	echo "Docker image is built: $$(cat $@)"

push: .image.txt
	img=$$(cat $<)
	docker image tag "$${img}" yegor256/hone-paper
	docker image push --platform=linux/x86_64 yegor256/hone-paper

arXiv.zip: paper.pdf arXiv.sh
	$(PRINTF) "\n👉🏻 Packaging %s...\n" "$@"
	./arXiv.sh >>log.txt 2>&1
	$(PRINTF) '👇🏻 ZIP archive for arXiv saved to %s (%s)\n' "$@" "$$(du -sh "$@" | cut -f1)"

zenodo.zip: paper.pdf arXiv.zip zenodo.sh
	$(PRINTF) '\n👉🏻 Packaging %s...\n' "$@"
	./zenodo.sh >>log.txt 2>&1
	$(PRINTF) '👇🏻 ZIP archive for Zenodo saved to %s (%s)\n' "$@" "$$(du -sh "$@" | cut -f1)"

# Both entry points below need a modern Bash, since the recipes use arrays,
# which the Bash that macOS ships, still at version three, does not have:
define modern-bash
bash=$${BASH_VERSINFO:-0}
if [ "$${bash}" -lt 5 ]; then
    "$${SHELL}" --version
    ps -p $$
    echo "$${SHELL} version must be 5 or higher; current $${SHELL} version: $${bash}"
    exit 1
fi
endef

# What the Docker path asks of the host, which is Bash and a daemon and nothing
# else, because every other tool the experiment needs is inside the image. The
# full "env" below is for running the experiment without Docker:
.SILENT:
env-docker:
	$(modern-bash)
	if ! $(TIMEOUT) 10 docker ps -a >/dev/null 2>&1; then
		echo 'Docker is either not installed or its daemon did not answer in 10 seconds'
		exit 1
	fi
	echo "👌🏻 Docker answers, and the image carries the rest"

.SILENT:
env:
	$(modern-bash)
	# Hone plugin only falls back to Docker when the phino it expects is absent:
	if [ "$$(phino --version 2>/dev/null)" != '$(PHINO_VERSION)' ] \
		&& ! $(TIMEOUT) 10 docker ps -a >/dev/null 2>&1; then
		echo 'Docker is either not installed or its daemon did not answer in 10 seconds, while Hone plugin needs it to do its optimizations, since Phino $(PHINO_VERSION) is not installed locally'
		exit 1
	fi
	if ! echo 'foo' | $(GREP) -F 'foo' >/dev/null; then
		echo 'Your $(GREP) does not work as expected'
		exit 1
	fi
	if ! $(PRINTF) '%.2f' '0.00' >/dev/null 2>&1; then
		echo 'You must install GNU coreutils to enable floating point number printing'
		exit 1
	fi
	if ! pdftotext -v >/dev/null 2>&1; then
		echo 'You must install Poppler to enable PDF to text conversion'
		exit 1
	fi
	if ! aspell -v >/dev/null 2>&1; then
		echo 'You must install GNU Aspell to enable spell checking'
		exit 1
	fi
	if ! pdflatex --version >/dev/null 2>&1; then
		echo 'You must install LaTeX to enable PDF rendering'
		exit 1
	fi
	if ! $(FIND) --version >/dev/null 2>&1; then
		echo 'You must install GNU $(FIND)utils to enable file system traversing'
		exit 1
	fi
	if ! $(SED) --version >/dev/null 2>&1; then
		echo 'You must install GNU sed to enable gsed'
		exit 1
	fi
	if ! ruby --version >/dev/null 2>&1; then
		echo 'You must have Ruby installed to run quality checkers'
		exit 1
	fi
	if ! zip --version >/dev/null 2>&1; then
		echo 'You must have zip installed'
		exit 1
	fi
	if ! unzip -hh >/dev/null 2>&1; then
		echo 'You must have unzip installed'
		exit 1
	fi
	sh="$$(echo ~)/.sdkman/bin/sdkman-init.sh"
	if ! sdk version > /dev/null 2>&1 && [ ! -e "$${sh}" ]; then
		echo "Probably 'sdk' is not installed; we couldn't run 'sdk' and didn't $(FIND) its init file at $${sh}"
		exit 1
	fi
	echo "👌🏻 Your environment is good enough!"

.SILENT:
%.pdf: env paper.tex $(TEXS) $(TIKZ) $(TABLES) bibliography/main.bib _env/os.tex _env/cores.tex _env/ram.tex _env/ghz.tex _env/arch.tex _env/numbers.tex _env/repeat.tex _env/iterations.tex _env/warmups.tex _env/forks.tex _env/warm-forks.tex _env/slice.tex _env/corpus.tex _env/hone-version.tex _env/jeo-version.tex _env/phino-version.tex _env/mistake.tex _env/repos.tex _env/vendors.tex
	n=$$(basename "$@")
	n=$${n%.*}
	latexmk -pdf "$${n}" >>log.txt 2>&1
	# The benchmarks leave SdkMan pointing at whichever early-access JVM they
	# measured last, which is a rude thing to do to a developer's shell. The
	# switch back only happens when this JVM is already there, since
	# downloading one just to end the build would be even ruder:
	if [ -e "$${HOME}/.sdkman/candidates/java/24.0.2-zulu" ]; then
		source ./tables/sdk-use.sh 24.0.2-zulu
	fi
	echo "👇🏻 The PDF paper was successfully built and saved to $@ ($$(du -sh "$@" | cut -f1))"

premises: $(TABLES) premises.sh Makefile paper.pdf
	./premises.sh

texqc: paper.pdf Makefile
	texqc paper

.SILENT:
%/table.tex: %/Makefile $(SCRIPTS) Makefile $(STAMP)
	if [ "$(BYPASS)" == 'true' ]; then
		touch $@
		cat $@
		echo "👍🏻 TeX table recalculation bypassed"
	else
		start=$$(date '+%s.%N')
		$(PRINTF) "\n👉🏻 Making TeX table: %s...\n" "$@"
		$(MAKE) -e -C "$$(dirname $@)" table.tex
		sec=$$(perl -E "say int($$(date '+%s.%N') - $${start})")
		$(PRINTF) '👍🏻 TeX table was built for \e[1m%s\e[0m in %ds\n\n' "$@" "$${sec}"
		$(PRINTF) '%'\''d\\endinput' "$${sec}" > "$$(dirname $@)/seconds.tex"
	fi

create-fake-tables: _env/numbers.tex _env/repeat.tex _env/iterations.tex _env/warmups.tex _env/forks.tex _env/warm-forks.tex _env/slice.tex _env/corpus.tex _env/os.tex _env/cores.tex _env/ram.tex _env/ghz.tex _env/arch.tex _env/repos.tex _env/vendors.tex
	for t in $(TABLES); do
		$(PRINTF) '\\tbd{table skipped}' > "$${t}"
		$(PRINTF) '0\\endinput' > "$$(dirname $${t})/time.tex"
	done
	for s in sink-free beyond fusibility spread extended chained seeded; do
		$(PRINTF) '\\tbd{n/a}\\endinput' > "tables/stream-frequency/$${s}.tex"
	done
	for q in fusible lifted warm-least warm-most warm-exceptions gain rest-least rest-most rest-peak rest-verdict stateful-verdict span suite-pipelines cold-gain cold-least worst worst-warm worst-verdict worst-ops-base worst-ops-hone int-gain int-least int-share-least int-share-most int-verdict peak tuned jit-least jit-most alloc-base alloc-hone alloc-cut band band-widest ops-base ops-hone inline-base inline-hone inline-relay inline-all-base inline-all-hone splits-base splits-hone; do
		$(PRINTF) '\\tbd{n/a}\\endinput' > "tables/sabj25-jvms/$${q}.tex"
	done
	for q in hone-least hone-most share-least share-most verdict; do
		$(PRINTF) '\\tbd{n/a}\\endinput' > "tables/oss-repos/$${q}.tex"
	done
	for q in programs pipelines values operations grammar fused cut broken mismatches faults verdict rejected; do
		$(PRINTF) '\\tbd{n/a}\\endinput' > "tables/random-pipelines/$${q}.tex"
	done
	for q in cells fused intact rejected everywhere objectonly nevermixed elsewhere arg-capturing arg-methodref arg-object unmixed refusal verdict; do
		$(PRINTF) '\\tbd{n/a}\\endinput' > "tables/fusion-coverage/$${q}.tex"
	done
	mkdir -p _env
	$(PRINTF) '0.0.0' > _env/jeo-version.tex
	$(PRINTF) '0.0.0' > _env/hone-version.tex
	$(PRINTF) '0.0.0' > _env/phino-version.tex
	$(PRINTF) '0.00' > _env/mistake.tex

.SILENT:
_env/mistake.tex: Makefile ./tables/count-mistake.sh $(TABLES)
	mkdir -p "$$(dirname "$@")"
	./tables/count-mistake.sh $@
	echo "The maximum mistake is $$(cat $@)"

.SILENT:
_env/hone-version.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$(HONE_VERSION)" > $@
	echo "HONE version: $$(cat $@)"

.SILENT:
_env/phino-version.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$(PHINO_VERSION)" > $@
	echo "PHINO version: $$(cat $@)"

.SILENT:
_env/jeo-version.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$(JEO_VERSION)" > $@
	echo "JEO version: $$(cat $@)"

.SILENT:
_env/numbers.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(NUMBERS)")" > $@
	echo "Numbers: $$(cat $@)"

.SILENT:
_env/repeat.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(REPEAT)")" > $@
	echo "Repeat: $$(cat $@)"

.SILENT:
_env/iterations.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(ITERATIONS)")" > $@
	echo "Iterations: $$(cat $@)"

.SILENT:
_env/warmups.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(WARMUPS)")" > $@
	echo "Warmup iterations: $$(cat $@)"

.SILENT:
_env/repos.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(REPOS)")" > $@
	echo "Repos: $$(cat $@)"

.SILENT:
_env/forks.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(FORKS)")" > $@
	echo "Forks: $$(cat $@)"

.SILENT:
_env/warm-forks.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(WARM_FORKS)")" > $@
	echo "Warm forks: $$(cat $@)"

.SILENT:
_env/slice.tex: Makefile $(STAMP)
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$(SLICE)" > $@
	echo "Slice: $$(cat $@)"

.SILENT:
_env/vendors.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(VENDORS)")" > $@
	echo "Vendors: $$(cat $@)"

.SILENT:
_env/corpus.tex: Makefile $(STAMP)
	source tables/functions.sh
	mkdir -p "$$(dirname "$@")"
	$(PRINTF) '%s\\endinput' "$$(numeral "$(CORPUS)")" > $@
	echo "Corpus: $$(cat $@)"

.SILENT:
_env/os.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			$(PRINTF) '%s %s' \
				"$$(sw_vers -productName | xargs)" \
				"$$(sw_vers -productVersion | xargs)"
		elif [ "$$(uname)" == 'Linux' ]; then
			name=$($(GREP) '^NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
			version=$($(GREP) '^VERSION_ID=' /etc/os-release | cut -d= -f2 | tr -d '"')
			if [ -z "$${name}" ]; then
				$(PRINTF) 'Ubuntu %s' "$$(lsb_release -r -s)"
			else
				$(PRINTF) '%s %s' "$${name}" "$${version}"
			fi
		else
			echo "Unknown OS, can't get its name"
			exit 1
		fi
		$(PRINTF) '\\endinput\n'
	) > $@
	echo "OS: $$(cat $@)"

.SILENT:
_env/cores.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			$(PRINTF) '%d' "$$(sysctl -n hw.ncpu | xargs)"
		elif [ "$$(uname)" == 'Linux' ]; then
			$(PRINTF) '%d' "$$(nproc | xargs)"
		else
			echo "Unknown OS, can't count cores"
			exit 1
		fi
		$(PRINTF) '\\endinput\n'
	) > $@
	echo "Cores: $$(cat $@)"

.SILENT:
_env/ram.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			$(PRINTF) '%d' "$$(( $$(sysctl -n hw.memsize) / 1024 / 1024 / 1024 ))"
		elif [ "$$(uname)" == 'Linux' ]; then
			$(PRINTF) '%d' "$$(( $$($(GREP) MemTotal /proc/meminfo | awk '{print $$2}') / 1024 / 1024 ))"
		else
			echo "Unknown OS, can't get memory size"
			exit 1
		fi
		$(PRINTF) '\\endinput\n'
	) > $@
	echo "RAM: $$(cat $@)"

.SILENT:
_env/ghz.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		if [ "$$(uname)" == 'Darwin' ]; then
			cpu=$$(sysctl -n machdep.cpu.brand_string)
			case "$${cpu}" in
			  *M1*) $(PRINTF) '3.2' ;;
			  *M2*) $(PRINTF) '3.5' ;;
			  *M3*) $(PRINTF) '4.0' ;;
			  *) $(PRINTF) "$${cpu}" ;;
			esac
		elif [ "$$(uname)" == 'Linux' ]; then
			# An emulated or virtualized CPU publishes no clock in /proc/cpuinfo,
			# and an empty one here would have the paper claim a machine that
			# runs at no speed at all:
			ghz=$$(awk '/MHz/ {printf "%.2f\n", $$4/1000}' /proc/cpuinfo | head -1 | xargs)
			# The fallback is spelled out instead of being the default of the
			# expansion above, since the brace it opens would end that expansion
			# early and leave the closing one in the TeX, where it is an error:
			if [ -z "$${ghz}" ]; then
				ghz='\tbd{n/a}'
			fi
			$(PRINTF) '%s' "$${ghz}"
		else
			echo "Unknown OS, can't get GHz"
			exit 1
		fi
		$(PRINTF) '\\endinput\n'
	) > $@
	echo "GHz: $$(cat $@)"

.SILENT:
_env/arch.tex: Makefile
	mkdir -p "$$(dirname "$@")"
	(
		$(PRINTF) '%s' "$$(uname -m | sed 's/_/\\_/g')"
		$(PRINTF) '\\endinput\n'
	) > $@
	echo "Arch: $$(cat $@)"

.SILENT:
$(STAMP):
	touch $@

.SILENT:
clean:
	git clean -fdX
	for d in $(SUBDIRS); do
		$(MAKE) -C "$${d}" clean
	done

include eloquence/eloquence.defs
