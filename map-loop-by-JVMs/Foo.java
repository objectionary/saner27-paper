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
 * Compare map vs loop.
 *
 * @since 0.1
 */
@BenchmarkMode(Mode.AverageTime)
@OutputTimeUnit(TimeUnit.MILLISECONDS)
@Warmup(iterations = 20, time = 100, timeUnit = TimeUnit.MILLISECONDS)
@Measurement(iterations = 20, time = 100, timeUnit = TimeUnit.MILLISECONDS)
@State(Scope.Benchmark)
@Fork(1)
public class Foo {

    private static final Integer[] VALUES = IntStream.range(0, 10_000_000)
        .boxed()
        .toArray(Integer[]::new);

    @Benchmark
    public long map() {
       return Stream.of(VALUES)
           .map(x -> x * x)
           .filter(x -> x % 17 == 0)
           .map(x -> x + 1)
           .mapToInt(Integer::intValue)
           .sum();
    }

    @Benchmark
    public long loop() {
        long sum = 0L;
        for (int i = 0; i < VALUES.length; ++i) {
            int x = VALUES[i] * VALUES[i];
            if (x % 17 != 0) {
                continue;
            }
            x = x + 1;
            sum += x;
        }
        return sum;
    }

}
