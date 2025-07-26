/*
 * SPDX-FileCopyrightText: Copyright (c) 2023-2025 Objectionary.com
 * SPDX-License-Identifier: MIT
 */
package benchmarks;

import java.util.concurrent.TimeUnit;
import java.util.function.BiConsumer;
import java.util.function.Consumer;
import java.util.stream.IntStream;
import java.util.stream.Stream;
import org.openjdk.jmh.annotations.Benchmark;
import org.openjdk.jmh.annotations.BenchmarkMode;
import org.openjdk.jmh.annotations.Fork;
import org.openjdk.jmh.annotations.Measurement;
import org.openjdk.jmh.annotations.Mode;
import org.openjdk.jmh.annotations.OutputTimeUnit;
import org.openjdk.jmh.annotations.Scope;
import org.openjdk.jmh.annotations.State;
import org.openjdk.jmh.annotations.Warmup;

/**
 * Compare flatMap vs mapMulti.
 *
 * @since 0.1
 */
@BenchmarkMode(Mode.AverageTime)
@OutputTimeUnit(TimeUnit.MILLISECONDS)
@Warmup(iterations = 5, time = 100, timeUnit = TimeUnit.MILLISECONDS)
@Measurement(iterations = 10, time = 100, timeUnit = TimeUnit.MILLISECONDS)
@State(Scope.Benchmark)
@Fork(1)
public class FlatMapVsMapMulti {

    private static final Integer[] VALUES = IntStream.range(0, 10_000_000)
        .boxed()
        .toArray(Integer[]::new);

    // @Benchmark
    // public void mapMulti() {
    //    Stream.of(VALUES)
    //        .mapMulti(
    //            (BiConsumer<Integer, Consumer<Integer>>)
    //                (item, consumer) -> consumer.accept(item + 1)
    //        )
    //        .count();
    // }

    @Benchmark
    public void flatMap() {
        Stream.of(VALUES)
            .flatMap(x -> Stream.of(x + 1))
            .count();
    }

}
