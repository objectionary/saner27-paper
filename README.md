# Java Stream Fusion via 𝜑-Calculus (LaTeX Paper)

[![latexmk](https://github.com/objectionary/stream-fusion-using-phi/actions/workflows/make.yml/badge.svg)](https://github.com/objectionary/stream-fusion-using-phi/actions/workflows/make.yml)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](https://github.com/objectionary/hone-paper/blob/master/LICENSE.txt)

This repository contains the experimental artifacts
  and the research paper in LaTeX.

Auto-generated PDF is here: [paper.pdf] (built by the [CI workflow]).

In order to reproduce the experiments and then compile the paper,
  you need to run:

```bash
git clone --recurse-submodules https://github.com/objectionary/hone-paper.git
make REPEAT=2 NUMBERS=15
```

If issues occur, check the `log.txt` file.

You can provide the following variables:

* `REPEAT=5` requests five repetitive test runs
(recommended: 10)
* `NUMBERS=7` makes our tests use seven million numbers in test arrays
(recommended: 100)
* `VENDORS=3` makes our tests use no more than three JVM vendors
(recommended: 10)
* `REPOS=5` passes five open source repositories through Hone
(recommended: 15)
* `ITERATIONS=3` requests JMH to do three measuring iterations
(recommended: 10)
* `WARMUPS=2` requests JMH to do two warming-up iterations
(recommended: 10)
* `CORPUS=40` scans forty library JARs for stream operations
(recommended: 500)
* `PIPELINES=20` puts twenty random pipelines in every generated program
(recommended: 50)

By default, all these parameters are set to their minimums.

Run `make clean ultimate` to use all recommended values.

> [!WARNING]
> The entire build, if you use recommended values,
> may take around **three hours**.

## Prerequisites

You need to have these ingredients installed:

* [GNU Make] 4+
* [Docker] (even if you run it with `make`, not `docker`)
* LaTeX with packages (see [DEPENDS.txt](/DEPENDS.txt) for their full list)
* [Poppler]
* [SdkMan]
* Ruby 3.3+
* [GNU Bash] 5+ (not the bash installed by default!)
* [GNU coreutils], esp. `print`, `awk`, `sed`, `grep`, and `find`
* [Vale]
* [GNU Aspell]
* [texsc]
* [texqc]

The build is not supported on Windows.
You need either Ubuntu or macOS.

## Docker

You can run all experiments and then render the paper using Docker.
However, benchmark accuracy may be reduced.
Run it like this:

```bash
make docker REPEAT=2 NUMBERS=15
```

When finished, you will have `paper.pdf` built in your current directory.

The image is `linux/amd64`, because [Phino] ships no other binaries.
On Apple Silicon it therefore runs emulated, which is slow.
Emulation also costs one harness:
  neither QEMU nor Rosetta unblocks a thread that waits in `accept()`
  when the socket it waits on is closed,
  so JMH cannot shut its link server down and `tables/sabj25-jvms/`
  hangs after its first benchmark.
Time the benchmarks on an `x86_64` machine instead.

Ask for at least `REPOS=2`.
The container runs as `root`, and `apache/commons-io`,
  the first repository of `tables/oss-repos/projects.txt`,
  asserts in its tests that permissions are denied,
  which never happens to `root`,
  so that one repository alone leaves the harness nothing to quote.

The `make docker ultimate` command is not supported.
Instead, manually specify all parameters
  with their recommended values.

## Repository Structure

The subdirectories contain:

* `tex/` contains sections of the paper, in TeX.
* `tables/` contains a few directories with standalone Make projects
that run benchmarks and collect their results, producing TeX tables.
* `tables/streamliner-vs-sabj25/streamliner/` contains [Streamliner] source
code, without tests and some other files irrelevant to this experiment.
* `eloquence/` contains scripts for grammar checking of the LaTeX paper.
* `bibliography/` contains `main.bib` in BibTeX format.

[paper.pdf]: https://github.com/objectionary/hone-paper/blob/gh-pages/paper.pdf
[Phino]: https://github.com/objectionary/phino
[Poppler]: https://poppler.freedesktop.org/
[SdkMan]: https://sdkman.io/
[Vale]: https://vale.sh/docs/install
[GNU Aspell]: http://aspell.net/
[texqc]: https://rubygems.org/gems/texqc
[texsc]: https://rubygems.org/gems/texsc
[GNU Make]: https://www.gnu.org/software/make/
[Streamliner]: https://github.com/cs-au-dk/streamliner
[GNU Bash]: https://www.gnu.org/software/bash/
[CI workflow]: https://github.com/objectionary/hone-paper/actions/workflows/make.yml
[Docker]: https://www.docker.com/
[GNU coreutils]: https://www.gnu.org/software/coreutils/
