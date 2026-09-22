# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Emit a random Java program of stream pipelines, drawn from a typed grammar
# of the Stream API: each pipeline takes a source, up to six intermediate
# operations that respect the element type, and a terminal that reduces the
# stream to a value the program prints. The seed makes the program
# reproducible, and every pipeline is deterministic, since the experiment
# compares the printed values before and after rewriting and a random or
# unordered pipeline would differ from itself.
#
# Each pipeline gets a class of its own, with a main() that prints its value,
# because a class the JVM refuses to load takes down every method in it, and
# one pipeline per class keeps such a refusal from hiding the rest. The
# fixtures the pipelines read are literals rather than streams, so that the
# experiment measures pipelines and not the code that feeds them. The
# operations the program happens to use go to the file named last, one per
# line, which is how the harness reports the coverage it reached.
#
# Usage: perl pipelines.pl <seed> <pipelines> <package> <dir> <ops>
# Usage: perl pipelines.pl --grammar

use strict;
use warnings;
use File::Path qw(make_path);

my ($seed, $count, $package, $dir, $ops) = @ARGV;
die "usage: pipelines.pl <seed> <pipelines> <package> <dir> <ops>\n"
    unless (defined $seed && $seed eq '--grammar') || defined $ops;
srand($seed) unless $seed eq '--grammar';

# Each type collects the fragments valid for a stream of its elements. The
# "convert" entries carry the type they land in, "bound" groups what this
# grammar treats as the end of a fusible run, and a terminal is marked "whole"
# when it walks every element, since only those may follow a peek that the
# experiment counts.
#
# "stateful" holds the three operations the paper fuses under a static
# condition, and "bound" only the ones it leaves intact as boundaries, so a
# stretch the grammar builds out of stateless and stateful stages is a stretch
# the rules are meant to collapse. A stage draws from either group equally
# often, and a group of its own for skip() and dropWhile() would say the rules
# treat them apart from distinct(), which they do not.
my %types = (
    long => {
        sources => [
            'Arrays.stream(NUMBERS)',
            'LongStream.rangeClosed(1L, 40L)',
            'LongStream.of(3L, 1L, 4L, 1L, 5L, 9L, 2L, 6L)',
            'LongStream.iterate(1L, n -> n + 3L).limit(20L)',
        ],
        stateless => [
            'map(n -> n + 7L)',
            'map(n -> n * 2L)',
            'filter(n -> n % 2L == 0L)',
            'filter(n -> n > 3L)',
            'flatMap(n -> LongStream.of(n, n + 1L))',
            'mapMulti((n, sink) -> { sink.accept(n); sink.accept(n + 1L); })',
        ],
        stateful => [
            'distinct()',
            'skip(2L)',
            'dropWhile(n -> n < 5L)',
        ],
        bound => [
            'sorted()',
            'limit(7L)',
            'takeWhile(n -> n < 30L)',
        ],
        peek => 'peek(n -> SUM[0] += n)',
        convert => [
            ['mapToInt(n -> (int) n)', 'int'],
            ['mapToDouble(n -> n * 0.5)', 'double'],
            ['mapToObj(Long::toString)', 'string'],
            ['asDoubleStream()', 'double'],
            ['boxed()', 'boxed'],
        ],
        terminals => [
            ['sum()', 1],
            ['count()', 0],
            ['min().orElse(0L)', 1],
            ['max().orElse(0L)', 1],
            ['reduce(0L, Long::sum)', 1],
            ['average().orElse(0.0)', 1],
            ['summaryStatistics().getSum()', 1],
            ['anyMatch(n -> n > 10L)', 0],
            ['allMatch(n -> n >= 0L)', 0],
            ['noneMatch(n -> n < 0L)', 0],
            ['findFirst().orElse(-1L)', 0],
            ['toArray().length', 1],
        ],
    },
    int => {
        sources => [
            'Arrays.stream(INTS)',
            'IntStream.range(0, 30)',
            'IntStream.of(7, 2, 7, 9, 1)',
            'PROSE.chars()',
        ],
        stateless => [
            'map(n -> n + 3)',
            'map(n -> n ^ 5)',
            'filter(n -> n % 3 == 0)',
            'filter(n -> n < 20)',
            'flatMap(n -> IntStream.of(n, -n))',
            'mapMulti((n, sink) -> { sink.accept(n); sink.accept(n * 2); })',
        ],
        stateful => [
            'distinct()',
            'skip(3)',
            'dropWhile(n -> n < 4)',
        ],
        bound => [
            'sorted()',
            'limit(9)',
            'takeWhile(n -> n < 25)',
        ],
        peek => 'peek(n -> SUM[0] += n)',
        convert => [
            ['asLongStream()', 'long'],
            ['asDoubleStream()', 'double'],
            ['mapToLong(n -> n * 3L)', 'long'],
            ['mapToObj(Integer::toString)', 'string'],
        ],
        terminals => [
            ['sum()', 1],
            ['count()', 0],
            ['min().orElse(0)', 1],
            ['max().orElse(0)', 1],
            ['reduce(0, Integer::sum)', 1],
            ['average().orElse(0.0)', 1],
            ['summaryStatistics().getMax()', 1],
            ['anyMatch(n -> n == 9)', 0],
            ['noneMatch(n -> n > 1000)', 0],
            ['findFirst().orElse(-1)', 0],
            ['toArray().length', 1],
        ],
    },
    double => {
        sources => [
            'Arrays.stream(DECIMALS)',
            'DoubleStream.of(1.5, 2.25, 1.5, 8.125)',
            'DoubleStream.iterate(0.5, d -> d + 1.25).limit(12L)',
        ],
        stateless => [
            'map(d -> d + 0.75)',
            'map(d -> d * 1.5)',
            'filter(d -> d > 1.0)',
            'flatMap(d -> DoubleStream.of(d, d / 2.0))',
            'mapMulti((d, sink) -> { sink.accept(d); sink.accept(-d); })',
        ],
        stateful => [
            'distinct()',
            'skip(1L)',
            'dropWhile(d -> d < 2.0)',
        ],
        bound => [
            'sorted()',
            'limit(6L)',
            'takeWhile(d -> d < 40.0)',
        ],
        peek => 'peek(d -> SUM[0] += (long) d)',
        convert => [
            ['mapToLong(d -> (long) d)', 'long'],
            ['mapToInt(d -> (int) d)', 'int'],
            ['mapToObj(Double::toString)', 'string'],
        ],
        terminals => [
            ['sum()', 1],
            ['count()', 0],
            ['min().orElse(0.0)', 1],
            ['max().orElse(0.0)', 1],
            ['reduce(0.0, Double::sum)', 1],
            ['average().orElse(0.0)', 1],
            ['summaryStatistics().getCount()', 1],
            ['anyMatch(d -> d > 3.0)', 0],
            ['findFirst().orElse(-1.0)', 0],
            ['toArray().length', 1],
        ],
    },
    string => {
        sources => [
            'WORDS.stream()',
            'Stream.of("alpha", "beta", "alpha", "gamma", "delta")',
            'Arrays.stream(PROSE.split(" "))',
        ],
        stateless => [
            'map(s -> s + "!")',
            'map(String::toUpperCase)',
            'filter(s -> s.length() > 3)',
            'filter(s -> !s.isEmpty())',
            'flatMap(s -> Stream.of(s, s + "z"))',
            '<String>mapMulti((s, sink) -> { sink.accept(s); sink.accept(s + "?"); })',
        ],
        stateful => [
            'distinct()',
            'skip(1L)',
            'dropWhile(s -> s.length() < 2)',
        ],
        bound => [
            'sorted()',
            'limit(5L)',
            'takeWhile(s -> s.length() < 12)',
        ],
        peek => 'peek(s -> SUM[0] += s.length())',
        convert => [
            ['mapToInt(String::length)', 'int'],
            ['mapToLong(s -> (long) s.hashCode())', 'long'],
            ['mapToDouble(s -> s.length() / 2.0)', 'double'],
            ['map(s -> (long) s.length())', 'boxed'],
        ],
        terminals => [
            ['collect(Collectors.joining("-"))', 1],
            ['count()', 0],
            ['toList().size()', 1],
            ['reduce("", String::concat)', 1],
            ['max(Comparator.naturalOrder()).orElse("")', 1],
            ['min(Comparator.naturalOrder()).orElse("")', 1],
            ['findFirst().orElse("")', 0],
            ['anyMatch(String::isEmpty)', 0],
            ['collect(Collectors.counting())', 1],
        ],
    },
    boxed => {
        sources => [
            'LIST.stream()',
            'Stream.of(5L, 3L, 5L, 11L)',
        ],
        stateless => [
            'map(n -> n + 1L)',
            'filter(n -> n % 3L == 0L)',
            'flatMap(n -> Stream.of(n, n + 2L))',
            '<Long>mapMulti((n, sink) -> { sink.accept(n); sink.accept(n * 3L); })',
        ],
        stateful => [
            'distinct()',
            'skip(2L)',
            'dropWhile(n -> n < 3L)',
        ],
        bound => [
            'sorted()',
            'limit(8L)',
            'takeWhile(n -> n < 60L)',
        ],
        peek => 'peek(n -> SUM[0] += n)',
        convert => [
            ['mapToLong(Long::longValue)', 'long'],
            ['mapToInt(Long::intValue)', 'int'],
            ['mapToDouble(Long::doubleValue)', 'double'],
            ['map(Object::toString)', 'string'],
        ],
        terminals => [
            ['count()', 0],
            ['toList().size()', 1],
            ['reduce(0L, Long::sum)', 1],
            ['max(Comparator.naturalOrder()).orElse(0L)', 1],
            ['collect(Collectors.toList()).size()', 1],
            ['anyMatch(n -> n > 100L)', 0],
            ['findFirst().orElse(0L)', 0],
        ],
    },
);

sub pick { my @all = @{$_[0]}; return $all[int rand @all] }

# The operation a fragment calls first, which is the one it contributes to
# the coverage the harness reports: "stream" of "Arrays.stream(NUMBERS)",
# "mapMulti" of "<String>mapMulti(...)", "min" of "min().orElse(0L)".
sub named { return ($_[0] =~ /(\w+)\(/)[0] }

# Every operation the grammar can reach, over all types, which is the
# denominator of the coverage the experiment claims.
sub inventory {
    my %all = (peek => 1);
    for my $type (keys %types) {
        for my $kind (qw(sources stateless stateful bound)) {
            $all{named($_)} = 1 for @{$types{$type}{$kind}};
        }
        for my $kind (qw(convert terminals)) {
            $all{named($_->[0])} = 1 for @{$types{$type}{$kind}};
        }
    }
    return sort keys %all;
}

if ($seed eq '--grammar') {
    print "$_\n" for inventory();
    exit 0;
}

# One pipeline, as the body of a method: the stages come from the grammar of
# the type the previous stage produced, and the operations are listed so the
# harness can report which of them the experiment has covered.
sub pipeline {
    my @used;
    my $type = pick([sort keys %types]);
    my $text = pick($types{$type}{sources});
    push @used, named($text);
    my $peeked = 0;
    my $stages = 1 + int rand 6;
    for (1 .. $stages) {
        my $kind = pick(['stateless', 'stateless', 'stateful', 'bound', 'convert', 'peek']);
        if ($kind eq 'peek') {
            next if $peeked;
            $peeked = 1;
            $text .= "\n            ." . $types{$type}{peek};
            push @used, 'peek';
            next;
        }
        if ($kind eq 'convert') {
            my $step = pick($types{$type}{convert});
            $text .= "\n            ." . $step->[0];
            push @used, named($step->[0]);
            $type = $step->[1];
            next;
        }
        my $step = pick($types{$type}{$kind});
        $text .= "\n            ." . $step;
        push @used, named($step);
    }
    # A peek is only comparable behind a terminal that walks the whole
    # stream, since count() may skip the pipeline and a short-circuit stops
    # it early, and both would count a different number of peeks.
    my @ends = grep { !$peeked || $_->[1] } @{$types{$type}{terminals}};
    my $end = pick(\@ends);
    $text .= "\n            ." . $end->[0];
    push @used, named($end->[0]);
    return ($text, \@used);
}

my $numbers = join ', ', map { "${_}L" } 1 .. 50;
my $ints = join ', ', 1 .. 40;
my $decimals = join ', ', map { sprintf '%.2f', $_ / 4 } 1 .. 20;
my $list = join ', ', map { "${_}L" } 1 .. 30;

make_path($dir);
my %covered;
for my $i (1 .. $count) {
    my ($text, $used) = pipeline();
    $covered{$_} = 1 for @{$used};
    my $class = sprintf 'P%04d', $i;
    open my $java, '>', "${dir}/${class}.java"
        or die "cannot write ${dir}/${class}.java: $!\n";
    print {$java} <<"CLASS";
// SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
// SPDX-License-Identifier: MIT

// Generated by pipelines.pl from seed ${seed}. Do not edit: the file exists
// to be compiled, rewritten, and run twice, and the values it prints are the
// oracle of the differential experiment.

package ${package};

import java.util.Arrays;
import java.util.Comparator;
import java.util.List;
import java.util.stream.Collectors;
import java.util.stream.DoubleStream;
import java.util.stream.IntStream;
import java.util.stream.LongStream;
import java.util.stream.Stream;

public final class ${class} {

    private static final long[] NUMBERS = {${numbers}};

    private static final int[] INTS = {${ints}};

    private static final double[] DECIMALS = {${decimals}};

    private static final List<Long> LIST = List.of(${list});

    private static final List<String> WORDS =
        List.of("stream", "fuse", "phi", "calculus", "stream", "bytecode", "rule");

    private static final String PROSE = "the quick brown fox jumps over the lazy dog";

    private static final long[] SUM = new long[1];

    private ${class}() {
    }

    private static String pipe() {
        return String.valueOf(
            ${text}
        );
    }

    public static void main(final String... args) {
        System.out.println("${class}=" + pipe());
        System.out.println("${class}.peeked=" + SUM[0]);
    }
}
CLASS
    close $java;
}

open my $fh, '>', $ops or die "cannot write ${ops}: $!\n";
print {$fh} "$_\n" for sort keys %covered;
close $fh;
