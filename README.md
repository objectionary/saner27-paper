# Fusing All Sink-Free Java Stream Operations into `mapMulti`

[![latexmk](https://github.com/objectionary/saner27-paper/actions/workflows/make.yml/badge.svg)](https://github.com/objectionary/saner27-paper/actions/workflows/make.yml)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](https://github.com/objectionary/saner27-paper/blob/master/LICENSE.txt)
[![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.24773358.svg)](https://doi.org/10.5281/zenodo.24773358)

This repository contains the experimental artifacts
  and the LaTeX sources of the paper,
  accepted for publication at [SANER 2027],
  the IEEE International Conference on
  Software Analysis, Evolution and Reengineering.

Auto-generated PDF is here: [paper.pdf] (built by the [CI workflow]).

If you use these artifacts, please cite the paper
  (the metadata is also in [CITATION.cff](/CITATION.cff)):

```bibtex
@inproceedings{bugayenko2027fusing,
  author    = {Bugayenko, Yegor and Trunnikov, Maxim and Zakharov, Vladimir},
  title     = {Fusing All Sink-Free Java Stream Operations into mapMulti},
  booktitle = {Proceedings of the IEEE International Conference on
               Software Analysis, Evolution and Reengineering (SANER)},
  publisher = {IEEE},
  year      = {2027}
}
```

In order to reproduce the experiments and then compile the paper,
  you need to run:

```bash
git clone --recurse-submodules https://github.com/objectionary/saner27-paper.git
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
* `REPO_REPEAT=3` runs the test suite of each of them three times
(recommended: 4)
* `ITERATIONS=3` requests JMH to do three measuring iterations
(recommended: 10)
* `WARMUPS=2` requests JMH to do two warming-up iterations
(recommended: 10)
* `FORKS=4` measures the cold regime in four freshly started JVMs
(recommended: 10)
* `WARM_FORKS=4` measures the warm regime in four freshly started JVMs
(recommended: 8)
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

When finished, you will have `paper.pdf` in your current directory,
  and `zenodo.zip` beside it, which holds that PDF,
  the LaTeX sources as `arXiv.zip`,
  this whole repository at the commit that produced the run,
  the raw data of every harness,
  the `Dockerfile` naming each tool version the numbers were measured under,
  the log the run wrote,
  and the released jars and sources of the tools under study.
That one archive is what a run is worth keeping:
  it travels off the machine that measured it,
  and it is what gets uploaded to Zenodo.

The image is `linux/amd64`, because [Phino] ships no other binaries.
On Apple Silicon it therefore runs emulated, which is slow.
Emulation also costs one harness:
  QEMU never unblocks a thread that waits in `accept()`
  when the socket it waits on is closed,
  so JMH cannot shut its link server down and `tables/sabj25-jvms/`
  hangs after its first benchmark.
Time the benchmarks on an `x86_64` machine instead.

The repositories of `tables/oss-repos/` are built inside the container
  by an unprivileged user, not by `root`,
  since a third of their test suites assert that the operating system
  refuses a write or a delete, and `root` is refused nothing.

The `make docker ultimate` command is not supported.
Instead, manually specify all parameters
  with their recommended values.

## How to Run in AWS EC2

The instance must be `x86_64`, because [Phino] publishes binaries for nothing
  else, and because JMH hangs in `tables/sabj25-jvms/` under emulation.
It must also be bare metal.
A shared instance is a slice of a host: Nitro does not oversubscribe its cores,
  but the last-level cache and the memory bandwidth of the socket belong to
  whoever else is on that host, and nothing inside the guest can see that
  traffic, let alone bound it.
These benchmarks read differences of a few percent per item,
  so it lands in the numbers.
An `m5zn.metal` with Ubuntu 24.04 is enough,
  and it is the smallest x86 host AWS rents whole:
  twenty four cores at 4.5GHz, 192Gb of RAM.
Nothing here needs that much memory,
  but a host is rented entire or not at all, and billed that way,
  so expect several times the price of the shared instance that would do.
Ask for a 120Gb `gp3` root volume explicitly,
  since the default eight gigabytes do not even hold the Docker image,
  and allow a few extra minutes for a bare-metal machine to boot.
Metal settles the burstable question too:
  no `t3` is ever bare, and their CPU credits throttle the benchmarks
  and spoil their timings.

Metal narrows the band the numbers sit in;
  it does not order two cells that sit inside it.
Which benchmark loses most when cold has swapped between runs
  over a gap of two parts in a thousand,
  and GC timing or the order the compiler picks its methods in
  is enough to flip such a pair on any machine.
The prose therefore renders that ranking from the data
  rather than naming a benchmark,
  and `tables/sabj25-jvms/check-claims.sh` fails the build
  when the numbers stop supporting what the paper says.

Install `docker-ce` and `docker-buildx-plugin` from Docker's own repository,
  because the `docker.io` package of Ubuntu knows nothing about the `--load`
  flag that the image build uses.
Then install `git` and `make`, and add the login user to the `docker` group.
Nothing else belongs on the machine:
  the experiment carries its own TeX, Java, Maven, and Phino inside the image,
  and `make docker` checks the host for Bash and Docker only.

Clone the repository with `--recursive`,
  or run `git submodule update --init` right after cloning,
  or else `make` refuses every target,
  since it includes `eloquence/eloquence.defs` while reading its own makefile.
Start the experiment through `setsid` and `nohup`,
  so that a dropped SSH session does not take it down,
  for instance `make docker REPEAT=2 NUMBERS=15 REPOS=2 CORPUS=20`.
Keep `CORPUS` above one, or the frequency table has nothing to report.

When the run finishes, copy `zenodo.zip` off the machine and unpack it.
The rendered `paper.pdf` is inside, next to the sources it was rendered from
  and the CSV files the harnesses measured,
  so nothing has to be built again on the machine that reads it.
Then terminate the instance, since nothing on it is needed any more.

## Repository Structure

The subdirectories contain:

* `tex/` contains sections of the paper, in TeX.
* `tables/` contains a few directories with standalone Make projects
that run benchmarks and collect their results, producing TeX tables.
* `tables/fusion-coverage/` is the one of them with no knob:
it asks the same question of every sink-free operation on every stream
shape, and a sample of that matrix would answer RQ1 for a sample of the
Stream API.
* `tables/streamliner-vs-sabj25/streamliner/` contains [Streamliner] source
code, without tests and some other files irrelevant to this experiment.
* `eloquence/` contains scripts for grammar checking of the LaTeX paper.
* `bibliography/` contains `main.bib` in BibTeX format.

[SANER 2027]: https://conf.researchr.org/home/saner-2027
[paper.pdf]: https://github.com/objectionary/saner27-paper/blob/gh-pages/paper.pdf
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
[CI workflow]: https://github.com/objectionary/saner27-paper/actions/workflows/make.yml
[Docker]: https://www.docker.com/
[GNU coreutils]: https://www.gnu.org/software/coreutils/
