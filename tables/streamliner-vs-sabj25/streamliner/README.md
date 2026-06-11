# Reduced Version of Streamliner

This is a reduced version of [Streamliner], stream fusion/unrolling
  software that optimizes Java Stream pipelines into procedural loops,
  vendored here from the [soap26-paper] repository
  (which in turn forked it from the original).
It is used by `../make-strm.sh` only as a transformer:
  no Streamliner benchmarks are timed.

Changes inherited from the [soap26-paper] fork:

* The Bash `jmh.sh` script was replaced with a `Makefile`
* All unit tests were removed (some of them didn't work)
* All benchmarks except one (`TestStream`) were removed
* JMH and ASM versions were upgraded in `pom.xml`
* The build was fixed for JDK 9+ (it didn't work)

Changes made in this copy:

* WALA is pinned to 1.5.5, since 1.7.2 breaks the compilation
* `InterproceduralTypePointerAnalysis.traceHeap()` also accepts
  `char` and `short` static fields, which appear in the stream
  library of JDK 25+
* `TransformSabj25.java` was added, a driver that transforms
  `sabj25.Main` one benchmark method at a time
* `paper/Misc.java` was vendored from the `tables/` directory
  of [soap26-paper], so that the `TestStream` benchmarks compile

[Streamliner]: https://github.com/cs-au-dk/streamliner
[soap26-paper]: https://github.com/objectionary/soap26-paper
