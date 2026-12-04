# CLAUDE.md

This repo is a LaTeX paper on Java stream fusion via phi-calculus.
The benchmarking machinery lives in `tables/sabj25-jvms/`.
A second harness, `tables/streamliner-vs-sabj25/`, checks whether Streamliner
  (vendored in its `streamliner/` subdirectory, WALA pinned to 1.5.5,
  patched for JDK 25+; see its README for provenance)
  can transform the same benchmarks;
  it runs no JMH timings, since Streamliner rejects all of them
  (reported as prose in `tex/results.tex`):
  `make-strm.sh` uses the vendored `TransformSabj25` driver to transform
  `sabj25.Main` one benchmark method at a time, writing per-method
  outcomes to `strms/jvm.methods`, plus a `strms/jvm.control` proving
  the fork still transforms its own Biboudis-style `TestStreamOpt`;
  `table.tex` renders the outcomes but is not included in the paper.

## What is measured

JMH benchmarks live in `sabj25/src/main/Main.java`, cloned from `SABJ25_REPO`.
Four stream pipelines over a fixed `long[]` of one million numbers are timed:
  `scalar`, `stateless`, `stateful`, and `megamorphic`.
Each pipeline ends in `verified()`, asserting its sum equals a known constant.
Each pipeline is timed twice: from plain `javac`, then after Hone rewrites it.

## How one build runs

`make-out.sh` builds the baseline with `mvn package` (no Hone profile).
`make-hone.sh` builds the optimized variant with the `-Phone` Maven profile,
  which runs the hone-maven-plugin `pull` and `optimize` goals,
  rewriting bytecode through JEO and PHINO `streams/*` rules to fuse pipelines.
Every harness passes `-Dhone.skip-verification=true`, since the check Hone
  0.31.0 turned on verifies each assembled class against a classpath holding
  the module's own `target/classes` alone, so a class touching a dependency
  is refused for a type the verifier cannot find; each harness runs what it
  rewrote and checks it more strictly than that.
Both invoke JMH, writing scores to `target/results.csv`.
`sdk-use.sh` switches the active JVM through SDKMAN before each build.
JMH runs in AverageTime mode, milliseconds (set in `Main.java`);
  `pom.xml` passes `-i ${iterations}` and `-wi ${warmups}`,
  and every iteration lasts `SLICE` milliseconds, which the paper quotes.

## How results become a TeX table

`jvms.txt` lists JVMs as `vendor suffix lts-version ea-version`;
  only the first `VENDORS` rows are used.
The build matrix is `RUNS` by `JVMS`, producing per-run CSVs
  `bases/NN+jvm.csv` (baseline) and `hones/NN+jvm.csv` (optimized).
`make-csv.sh` averages each benchmark's score over runs into `csvs/jvm.csv`,
  with columns: bench, base-avg, base-rsd, hone-avg, hone-rsd.
`functions.sh` supplies `average` and `rsd`, the relative standard deviation.
`make-table.sh` writes `table.tex` and a compact variant `table-compact.tex`.
Each JVM column shows Ratio (hone over base) and the averaged RSD.
Ratio below 1 means Hone is faster; it is red above 1.25 and green below 0.75.
`make-snippet.sh` extracts each pipeline's source into `main/<bench>.tex`.

## How the frequency corpus is built

`tables/stream-frequency/` counts stream operations in library bytecode.
`corpus.txt` is generated, not hand-written: `make-corpus.sh` lists the
  hand-picked `seeds.txt` first, then the artifacts that two BOMs pin
  (Spring Boot and Quarkus), ranked by the deps.dev `dependentCount`
  and kept only when Maven Central serves a jar for them.
Re-run it only to move the sampling frame, which `tex/results.tex` describes.
`make-scan.sh` downloads one jar per `CORPUS` line of `corpus.txt` and
  disassembles the classes referencing `java.util.stream` through `analyze.awk`.
Each `make-<name>.sh` renders one number the prose quotes;
  `totals.sh` sums the scans, and its `clusters()` emits the per-library
  pairs that `clustered()` in `functions.sh` bootstraps over.

## How the differential experiment runs

`tables/random-pipelines/` checks that the rewrite preserves behavior on code
  nobody wrote by hand.
`pipelines.pl` walks a typed grammar of the Stream API
  (`--grammar` prints every operation it can reach)
  and emits `PIPELINES` classes per run, one pipeline each,
  seeded by the run number, with literal fixtures and a `main` that prints
  the pipeline's value and its `peek` accumulator.
One pipeline per class is deliberate: a class the verifier rejects
  takes down every method in it, and phino's cost grows superlinearly
  with methods per class (fifty in one class exceeds ten minutes,
  fifty in fifty classes takes about five).
`make-run.sh` compiles with `mvn process-classes` (javac is the first check),
  runs every class, rewrites the same classes with the `-Phone` profile,
  runs them again, and compares the printed values by name;
  a rewritten class that refuses to run is counted and named in
  `outs/NN.broken` rather than raising, since that outcome is a result.
Each run writes one row to `runs/NN+PIPELINES.csv`:
  `run,pipelines,values,operations,fused,before,after,mismatches,broken,seconds`
  plus `Fault/reason:count` pairs, where `values` counts what could be
  compared; the pipeline count is in every name, so raising the knob
  generates new programs rather than reusing the measured smaller ones.
`make-quotes.sh` renders the prose numbers, `verdict.tex` among them,
  which is a whole clause so the prose cannot claim a cleaner run than
  the data shows; `table.tex` is rendered but the paper does not include it.

## Knobs (root `Makefile`, see `README.md`)

`REPEAT`, `ITERATIONS`, `WARMUPS`, `NUMBERS`, and `VENDORS` all default to 1.
`make ultimate` raises them to the recommended values for the real paper.
`REPEAT` sets the run count (`RUNS=01,02,...`), which makes RSD meaningful.
`REPO_REPEAT` sets the run count of `tables/oss-repos/` alone (`REPO_RUNS`),
  since only its test times vary between runs and each run costs minutes.
`ITERATIONS` and `WARMUPS` flow into JMH; `VENDORS` picks how many JVMs, 1M numbers.
`FORKS` counts the JVMs of the cold and the interpreted regime, `WARM_FORKS`
  those of the warm one, since each regime is a separate `java -jar` call
  and the cloned harness would otherwise decide the warm count itself.
`CORPUS` picks how many of `corpus.txt`'s libraries the frequency scan reads.
`PIPELINES` picks how many random pipelines each generated program holds,
  and `REPEAT` doubles as the number of programs.
A `.stamp_...` file gates rebuilds, so a knob change re-runs benchmarks;
  `HONE_VERSION`, `JEO_VERSION`, and `PHINO_VERSION` are in that name too,
  since a version bump has to re-measure rather than relabel.
`tables/sabj25-jvms/` keeps a stamp of its own, over the knobs its runs read,
  because the root one reaches the tables and not the numbers under them:
  a run file is named after its run and its JVM, and nothing else.
`make BYPASS=true` reuses existing `table.tex` files without re-measuring.

## How the prose refers to other parts

A cross-reference never stands in parentheses, as in `(\cref{sec:method})`:
  either the sentence names the section, table, or figure itself,
  as in `as \cref{sec:method} explains`, or the reference goes.
