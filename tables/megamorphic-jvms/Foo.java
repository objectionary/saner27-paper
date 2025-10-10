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
 * Compare map vs loop.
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

    private static final int[] VALUES = IntStream.range(0, count())
        .toArray();

    private static int count() {
        final String env = System.getenv("NUMBERS");
        if (env == null) {
            return 10_000_000;
        }
        return Integer.parseInt(env) * 1_000_000;
    }

    @Benchmark
    public long map() {
        return IntStream.of(VALUES)
            .map(d -> d * 1)
            .map(d -> d * 2)
            .map(d -> d * 3)
            .map(d -> d * 4)
            .map(d -> d * 5)
            .map(d -> d * 6)
            .map(d -> d * 7)
            .sum();
    }

    @Benchmark
    public long loop() {
        long acc = 0;
        for (int i = 0; i < VALUES.length; i++) {
            acc += VALUES[i] * 1 * 2 * 3 * 4 * 5 * 6 * 7;
        }
        return acc;
    }

}
