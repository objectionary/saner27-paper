# Java Stream Fusion via 𝜑-Calculus (LaTeX Paper)

[![latexmk](https://github.com/objectionary/stream-fusion-using-phi/actions/workflows/make.yml/badge.svg)](https://github.com/objectionary/stream-fusion-using-phi/actions/workflows/make.yml)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](https://github.com/objectionary/hone-paper/blob/master/LICENSE.txt)

Auto-generated PDF is here: [paper.pdf].

This repository contains the paper and all its artifacts.
In order to rebuild them all and then compile the paper, you need to run:

```bash
make -e REPEAT=2 -e NUMBERS=15
```

You can provide the following variables via `-e`:

* `REPEAT=5` requests five repetitive test runs
(recommended: 10)
* `NUMBERS=7` makes our tests use seven million numbers in test arrays
(recommended: 100)
* `VENDORS=3` makes our tests use no more than three JVM vendors
(recommended: 10)

> [!WARNING]
> The entire build, if you use recommended numbers,
> may take around **three hours**.

## Prerequisites

You will need to have these ingredients installed:

* [GNU Make] 4+
* LaTeX with packages (see [DEPENDS.txt](/DEPENDS.txt) for their full list)
* [Poppler]
* [SdkMan]
* Ruby 3.3+
* [GNU Bash] 5+ (not the bash installed by default!)
* [Vale]
* [GNU Aspell]
* [texsc]
* [texqc]

The build will fail on Windows.
You need either Ubuntu or macOS.

## Docker

Of course, you can run all experiments and then render the paper using Docker.
However, be aware that the accuracy of benchmarks may suffer.

First, build the image
(will take some time,
because it has to install many Java versions from different vendors):

```bash
docker build -t hone-paper .
```

Then, run the experiments and generate the paper
(this also will take some time):

```bash
docker run --rm -v $(pwd):/hn -e REPEAT=1 -e NUMBERS=5 hone-paper
```

When finished, you should have `paper.pdf` built, in your current directory.

## Repository Structure

The subdirectories contain:

* `tex/` contains sections of the paper, in TeX.
* `tables/` contains a few directories with standalone Make projects
that run benchmarks and collect their results, producing TeX tabulars.
* `tikz/` contains TikZ diagrams for the paper.
* `streamliner/` contains [Streamliner] source code, without tests and
some other files irrelevant for our experiment.
* `eloquence/` contains scripts for grammar checking of the LaTeX paper.
* `bibliography/` contains `main.bib` in BibTeX format.

[paper.pdf]: https://github.com/objectionary/hone-paper/blob/gh-pages/paper.pdf
[Poppler]: https://poppler.freedesktop.org/
[SdkMan]: https://sdkman.io/
[Vale]: https://vale.sh/docs/install
[GNU Aspell]: http://aspell.net/
[texqc]: https://rubygems.org/gems/texqc
[texsc]: https://rubygems.org/gems/texsc
[GNU Make]: https://www.gnu.org/software/make/
[Streamliner]: https://github.com/cs-au-dk/streamliner
[GNU Bash]: https://www.gnu.org/software/bash/
