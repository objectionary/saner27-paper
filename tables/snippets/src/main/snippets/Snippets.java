// SPDX-FileCopyrightText: Copyright (c) 2026 Objectionary.com
// SPDX-License-Identifier: MIT
package snippets;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Random;
import java.util.Set;
import java.util.concurrent.TimeUnit;
import java.util.stream.Collectors;
import java.util.stream.IntStream;
import java.util.stream.LongStream;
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
 * The longest stream pipelines harvested verbatim from the source of three
 * mature open source projects (MyBatis, SQLite JDBC, and Vavr), each
 * transcribed into a standalone JMH benchmark that preserves the exact sequence
 * of stream operations while feeding it a fixed, seeded, synthetic input scaled
 * to a performance-relevant size. The pipelines were chosen to be the longest
 * representative ones each project applies to a java.util.stream, rather than
 * pipelines favorable to fusion: some chain several operations, and some end in
 * an operation that Hone leaves intact. Each benchmark folds its result into a
 * single long checked against a precomputed constant, so a rewrite that changes
 * behavior aborts the measurement, and returns that long so the JIT cannot
 * discard the work.
 *
 * @since 0.0.1
 */
@State(Scope.Thread)
@BenchmarkMode(Mode.AverageTime)
@OutputTimeUnit(TimeUnit.MILLISECONDS)
@Warmup(iterations = 3, time = 1)
@Measurement(iterations = 5, time = 2)
@Fork(2)
public class Snippets {

    private final List<Long> longs =
        LongStream.rangeClosed(1L, 1_000_000L).boxed().toList();

    private final List<String> strings =
        IntStream.range(0, 1_000_000).mapToObj(index -> "Type" + (index % 997)).toList();

    private final String[][] groups = IntStream.range(0, 250_000)
        .mapToObj(
            index -> new String[] {
                "a" + (index % 13), "b" + (index % 17), "c" + (index % 19), "d" + (index % 23),
            }
        )
        .toArray(String[][]::new);

    private final List<List<Object>> rows = IntStream.range(0, 200_000)
        .mapToObj(
            index -> Arrays.<Object>asList(
                "Type" + index, index, null, "v" + (index % 7), (long) index
            )
        )
        .collect(Collectors.toList());

    private final List<Integer> shuffled = Snippets.shuffle();

    @Benchmark
    public long mybatisSetMethods() {
        final Set<String> setters = this.strings.stream()
            .filter(name -> name.startsWith("Type1"))
            .filter(name -> name.length() > 6)
            .map(String::toUpperCase)
            .collect(Collectors.toSet());
        return Snippets.verified((long) setters.size(), 100L);
    }

    @Benchmark
    public long mybatisStatementAnnotations() {
        final Map<String, String> annotations = Arrays.stream(this.groups)
            .flatMap(Arrays::stream)
            .map(name -> name + "!")
            .collect(
                Collectors.toMap(name -> name, name -> name, (existing, duplicate) -> existing)
            );
        return Snippets.verified((long) annotations.size(), 72L);
    }

    @Benchmark
    public long mybatisConstructorArgs() {
        final Set<String> names = this.strings.stream()
            .map(property -> property.startsWith("Type1") ? null : property)
            .filter(Objects::nonNull)
            .collect(Collectors.toCollection(LinkedHashSet::new));
        return Snippets.verified((long) names.size(), 886L);
    }

    @Benchmark
    public long mybatisConstructorCandidates() {
        final List<Integer> candidates = this.strings.stream()
            .filter(name -> name.length() == 6)
            .map(String::length)
            .collect(Collectors.toList());
        return Snippets.verified((long) candidates.size(), 90_270L);
    }

    @Benchmark
    public long sqliteValuesQuery() {
        final String sql = this.rows.stream()
            .map(
                values -> "(" + values.stream()
                    .map(
                        value -> {
                            if (value instanceof String) {
                                return "'" + value + "'";
                            }
                            if (value == null) {
                                return "null";
                            }
                            return value.toString();
                        }
                    )
                    .collect(Collectors.joining(",")) + ")"
            )
            .collect(Collectors.joining(","));
        return Snippets.verified((long) sql.length(), 7_466_669L);
    }

    @Benchmark
    public long sqliteTableTypes() {
        final String joined = this.strings.stream()
            .map(type -> "'" + type.toUpperCase() + "'")
            .collect(Collectors.joining(","));
        return Snippets.verified((long) joined.length(), 9_889_651L);
    }

    @Benchmark
    public long vavrProduct() {
        final double result = this.longs.stream()
            .mapToDouble(Number::doubleValue)
            .reduce(0.0, (left, right) -> left + right % 7.0);
        return Snippets.verified((long) result, 2_999_998L);
    }

    @Benchmark
    public long vavrSortBy() {
        final List<Integer> sorted = this.shuffled.stream()
            .sorted((left, right) -> Integer.compare(left % 100, right % 100))
            .collect(Collectors.toList());
        return Snippets.verified(sorted.get(0).longValue(), 6_900L);
    }

    public static void main(final String[] args) {
        final Snippets snippets = new Snippets();
        System.out.println("mybatisSetMethods=" + snippets.mybatisSetMethods());
        System.out.println("mybatisStatementAnnotations=" + snippets.mybatisStatementAnnotations());
        System.out.println("mybatisConstructorArgs=" + snippets.mybatisConstructorArgs());
        System.out.println("mybatisConstructorCandidates=" + snippets.mybatisConstructorCandidates());
        System.out.println("sqliteValuesQuery=" + snippets.sqliteValuesQuery());
        System.out.println("sqliteTableTypes=" + snippets.sqliteTableTypes());
        System.out.println("vavrProduct=" + snippets.vavrProduct());
        System.out.println("vavrSortBy=" + snippets.vavrSortBy());
    }

    private static List<Integer> shuffle() {
        final List<Integer> list = new ArrayList<>(IntStream.range(0, 200_000).boxed().toList());
        Collections.shuffle(list, new Random(42L));
        return list;
    }

    private static long verified(final long sum, final long expected) {
        if (expected != 0L && sum != expected) {
            throw new IllegalStateException(
                String.format("the sum %d does not match the expected %d", sum, expected)
            );
        }
        return sum;
    }
}
