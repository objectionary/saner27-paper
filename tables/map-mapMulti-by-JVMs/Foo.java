/*
 * SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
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
 * Compare map vs mapMulti.
 *
 * <p>This example was taken from
 * <a href="https://dl.acm.org/doi/abs/10.1145/3428236">this paper</a>.</p>
 *
 * @since 0.1
 */
@BenchmarkMode(Mode.AverageTime)
@OutputTimeUnit(TimeUnit.MILLISECONDS)
@Warmup(iterations = 10, time = 100, timeUnit = TimeUnit.MILLISECONDS)
@Measurement(iterations = 10, time = 100, timeUnit = TimeUnit.MILLISECONDS)
@State(Scope.Benchmark)
@Fork(1)
public class Foo {

    private static final Integer[] VALUES = IntStream.range(0, count())
        .boxed()
        .toArray(Integer[]::new);

    private static int count() {
        final String env = System.getenv("NUMBERS");
        if (env == null) {
            return 10_000_000;
        }
        return Integer.parseInt(env) * 1_000_000;
    }

    @Benchmark
    public int map() {
        return Stream.of(VALUES)
            .map(d -> d * d)
            .mapToInt(Integer::intValue)
            .sum();
    }

    @Benchmark
    public int loop() {
        return Stream.of(VALUES)
            .mapMulti((Integer d, Consumer<Integer> consumer) -> {
                consumer.accept(d * d);
            })
            .mapToInt(Integer::intValue)
            .sum();
    }

}
