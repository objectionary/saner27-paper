#!/usr/bin/env perl
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Emits one Java class per cell of the fusion coverage matrix, plus a manifest
# naming the cells. A cell is an operation, the stream shape it runs on, and
# the shape of the argument it takes, and the question each class asks is
# whether Hone fuses that operation there.
#
# Every class holds one pipeline, in a method called "pipe", built as a source,
# a neighbour that is known to fuse, the operation under test, and a terminal.
# The neighbour is what makes the answer readable: two adjacent fusible
# operations collapse into one, so the operation count drops by one when the
# operation under test fuses and stays put when it does not. The neighbour is a
# filter when the operation under test is a map and a map otherwise, so that
# neither cell is measured against itself.
#
# That neighbour asks whether the operation fuses with an operation unlike
# itself, which is the question a mixed pipeline asks. It is not the only
# question: a rule may join two operations of one kind and leave the kinds
# unmixed. So every operation the JDK lets one write twice in a row is probed
# a second time against a copy of itself, and the two answers are kept apart.
#
# One pipeline per class is deliberate, for the reason random-pipelines gives:
# phino's cost grows superlinearly with the methods in one class.

use warnings;
use strict;

my ($package, $dir, $manifest) = @ARGV;
die "usage: probes.pl <package> <dir> <manifest>\n" unless defined $manifest;

# What each stream shape is made of: a source that constructs no intermediate
# operation, the two neighbours, and the terminal that folds it to one number.
my %shape = (
    'Stream' => {
        'source' => 'Stream.of(1L, 2L, 3L, 4L, 5L, 6L, 7L, 8L, 9L, 10L)',
        'map' => '.map(n -> n + 0L)',
        'filter' => '.filter(n -> n > 0L)',
        'terminal' => '.reduce(0L, (a, b) -> a + b)',
    },
    'Int' => {
        'source' => 'IntStream.rangeClosed(1, 10)',
        'map' => '.map(n -> n + 0)',
        'filter' => '.filter(n -> n > 0)',
        'terminal' => '.sum()',
    },
    'Long' => {
        'source' => 'LongStream.rangeClosed(1L, 10L)',
        'map' => '.map(n -> n + 0L)',
        'filter' => '.filter(n -> n > 0L)',
        'terminal' => '.sum()',
    },
    'Double' => {
        'source' => 'DoubleStream.of(1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0)',
        'map' => '.map(n -> n + 0.0)',
        'filter' => '.filter(n -> n > 0.0)',
        'terminal' => '.sum()',
    },
);

# The terminal that folds a stream of boxed elements, one entry per element
# type a conversion may produce.
my %boxed = (
    'Integer' => '.reduce(0, (a, b) -> a + b)',
    'Long' => '.reduce(0L, (a, b) -> a + b)',
    'Double' => '.reduce(0.0, (a, b) -> a + b)',
);

# One entry per operation and stream shape. "calls" holds the operation under
# test written four ways, "members" the helper a method reference or a
# functional object needs, and "terminal" overrides the shape's own terminal
# when the operation changes the shape of what flows downstream.
my @cells = ();

sub cell {
    my (%args) = @_;
    push @cells, {%args};
}

for my $name (sort keys %shape) {
    my $suffix = $name eq 'Stream' ? '' : $name;
    my $item = {
        'Stream' => 'Long', 'Int' => 'int',
        'Long' => 'long', 'Double' => 'double',
    }->{$name};
    my $one = {
        'Stream' => '1L', 'Int' => '1',
        'Long' => '1L', 'Double' => '1.0',
    }->{$name};
    my $three = {
        'Stream' => '3L', 'Int' => '3',
        'Long' => '3L', 'Double' => '3.0',
    }->{$name};
    my $unary = $name eq 'Stream'
        ? 'Function<Long, Long>' : "${name}UnaryOperator";
    my $applied = $name eq 'Stream' ? 'apply' : 'applyAs' . ucfirst($item);
    cell(
        'operation' => 'map', 'shape' => $name,
        'calls' => {
            'lambda' => ".map(n -> n + ${one})",
            'capturing' => '.map(n -> n + step)',
            'methodref' => '.map(Probe::stepped)',
            'object' => '.map(new Stepper())',
        },
        'members' => join("\n",
            "    static ${item} stepped(final ${item} num) {",
            "        return num + ${one};",
            '    }',
            "    static final class Stepper implements ${unary} {",
            '        @Override',
            "        public ${item} ${applied}(final ${item} num) {",
            "            return num + ${one};",
            '        }',
            '    }',
        ),
    );
    my $predicate = $name eq 'Stream' ? 'Predicate<Long>' : "${name}Predicate";
    cell(
        'operation' => 'filter', 'shape' => $name,
        'calls' => {
            'lambda' => ".filter(n -> n > ${one})",
            'capturing' => '.filter(n -> n > step)',
            'methodref' => '.filter(Probe::big)',
            'object' => '.filter(new Big())',
        },
        'members' => join("\n",
            "    static boolean big(final ${item} num) {",
            "        return num > ${one};",
            '    }',
            "    static final class Big implements ${predicate} {",
            '        @Override',
            "        public boolean test(final ${item} num) {",
            "            return num > ${one};",
            '        }',
            '    }',
        ),
    );
    my $consumer = $name eq 'Stream' ? 'Consumer<Long>' : "${name}Consumer";
    cell(
        'operation' => 'peek', 'shape' => $name,
        'calls' => {
            'lambda' => '.peek(n -> Probe.TRACE[0] += (long) n)',
            'capturing' => '.peek(n -> Probe.TRACE[0] += (long) n + step)',
            'methodref' => '.peek(Probe::traced)',
            'object' => '.peek(new Tracer())',
        },
        'members' => join("\n",
            "    static void traced(final ${item} num) {",
            '        Probe.TRACE[0] += (long) num;',
            '    }',
            "    static final class Tracer implements ${consumer} {",
            '        @Override',
            "        public void accept(final ${item} num) {",
            '            Probe.TRACE[0] += (long) num;',
            '        }',
            '    }',
        ),
    );
    cell(
        'operation' => 'distinct', 'shape' => $name,
        'calls' => {'none' => '.distinct()'},
    );
    cell(
        'operation' => 'skip', 'shape' => $name,
        'calls' => {'none' => '.skip(2)'},
    );
    cell(
        'operation' => 'dropWhile', 'shape' => $name,
        'calls' => {
            'lambda' => ".dropWhile(n -> n < ${three})",
            'capturing' => '.dropWhile(n -> n < step + 2)',
            'methodref' => '.dropWhile(Probe::small)',
            'object' => '.dropWhile(new Small())',
        },
        'members' => join("\n",
            "    static boolean small(final ${item} num) {",
            "        return num < ${three};",
            '    }',
            "    static final class Small implements ${predicate} {",
            '        @Override',
            "        public boolean test(final ${item} num) {",
            "            return num < ${three};",
            '        }',
            '    }',
        ),
    );
    my $stream = $name eq 'Stream' ? 'Stream' : "${name}Stream";
    my $inner = $name eq 'Stream' ? 'Stream<Long>' : $stream;
    my $flat = $name eq 'Stream'
        ? 'Function<Long, Stream<Long>>' : "${name}Function<${stream}>";
    cell(
        'operation' => 'flatMap', 'shape' => $name,
        'calls' => {
            'lambda' => ".flatMap(n -> ${stream}.of(n))",
            'capturing' => ".flatMap(n -> ${stream}.of(n + step))",
            'methodref' => '.flatMap(Probe::spread)',
            'object' => '.flatMap(new Spreader())',
        },
        'members' => join("\n",
            "    static ${inner} spread(final ${item} num) {",
            "        return ${stream}.of(num);",
            '    }',
            "    static final class Spreader implements ${flat} {",
            '        @Override',
            "        public ${inner} apply(final ${item} num) {",
            "            return ${stream}.of(num);",
            '        }',
            '    }',
        ),
    );
    my $emitter = $name eq 'Stream'
        ? 'BiConsumer<Long, Consumer<Long>>'
        : "${stream}.${name}MapMultiConsumer";
    my $sink = $name eq 'Stream' ? 'Consumer<Long>' : "${name}Consumer";
    my $multi = $name eq 'Stream' ? '.<Long>mapMulti' : '.mapMulti';
    cell(
        'operation' => 'mapMulti', 'shape' => $name,
        'calls' => {
            'lambda' => "${multi}((n, sink) -> sink.accept(n))",
            'capturing' => "${multi}((n, sink) -> sink.accept(n + step))",
            'methodref' => "${multi}(Probe::emit)",
            'object' => "${multi}(new Emitter())",
        },
        'members' => join("\n",
            "    static void emit(final ${item} num, final ${sink} sink) {",
            '        sink.accept(num);',
            '    }',
            "    static final class Emitter implements ${emitter} {",
            '        @Override',
            "        public void accept(final ${item} num, final ${sink} sink) {",
            '            sink.accept(num);',
            '        }',
            '    }',
        ),
    );
}

# The primitive conversions, written as "from this shape, to that one". The
# terminal moves with the target, since a conversion is the one operation that
# hands the rest of the pipeline a different kind of stream.
my @conversions = (
    ['mapToInt', 'Stream', 'Int', 'ToIntFunction<Long>', 'int',
        'n -> n.intValue()', 'Long'],
    ['mapToInt', 'Long', 'Int', 'LongToIntFunction', 'int',
        'n -> (int) n', 'long'],
    ['mapToInt', 'Double', 'Int', 'DoubleToIntFunction', 'int',
        'n -> (int) n', 'double'],
    ['mapToLong', 'Stream', 'Long', 'ToLongFunction<Long>', 'long',
        'n -> n', 'Long'],
    ['mapToLong', 'Int', 'Long', 'IntToLongFunction', 'long',
        'n -> n', 'int'],
    ['mapToLong', 'Double', 'Long', 'DoubleToLongFunction', 'long',
        'n -> (long) n', 'double'],
    ['mapToDouble', 'Stream', 'Double', 'ToDoubleFunction<Long>', 'double',
        'n -> n', 'Long'],
    ['mapToDouble', 'Int', 'Double', 'IntToDoubleFunction', 'double',
        'n -> n', 'int'],
    ['mapToDouble', 'Long', 'Double', 'LongToDoubleFunction', 'double',
        'n -> n', 'long'],
);

for my $row (@conversions) {
    my ($operation, $from, $to, $iface, $returns, $body, $item) = @{$row};
    my $applied = 'applyAs' . ucfirst(lc($to));
    $applied = 'applyAsInt' if $to eq 'Int';
    $applied = 'applyAsLong' if $to eq 'Long';
    $applied = 'applyAsDouble' if $to eq 'Double';
    (my $named = $body) =~ s/^n -> //;
    cell(
        'operation' => $operation, 'shape' => $from,
        'calls' => {
            'lambda' => ".${operation}(${body})",
            'capturing' => ".${operation}(n -> ${named} + step)",
            'methodref' => ".${operation}(Probe::converted)",
            'object' => ".${operation}(new Converter())",
        },
        'members' => join("\n",
            "    static ${returns} converted(final ${item} n) {",
            "        return ${named};",
            '    }',
            "    static final class Converter implements ${iface} {",
            '        @Override',
            "        public ${returns} ${applied}(final ${item} n) {",
            "            return ${named};",
            '        }',
            '    }',
        ),
        'terminal' => $shape{$to}{'terminal'},
    );
}

# mapToObj and boxed leave a primitive stream for a stream of boxes, so their
# terminal is the one that folds that box.
my @boxing = (
    ['mapToObj', 'Int', 'int', 'Long', 'n -> (long) n', 'IntFunction<Long>'],
    ['mapToObj', 'Long', 'long', 'Long', 'n -> n', 'LongFunction<Long>'],
    ['mapToObj', 'Double', 'double', 'Long', 'n -> (long) n',
        'DoubleFunction<Long>'],
);

for my $row (@boxing) {
    my ($operation, $from, $item, $box, $body, $iface) = @{$row};
    (my $named = $body) =~ s/^n -> //;
    cell(
        'operation' => $operation, 'shape' => $from,
        'calls' => {
            'lambda' => ".${operation}(${body})",
            'capturing' => ".${operation}(n -> ${named} + step)",
            'methodref' => ".${operation}(Probe::boxedUp)",
            'object' => ".${operation}(new Boxer())",
        },
        'members' => join("\n",
            "    static ${box} boxedUp(final ${item} n) {",
            "        return ${named};",
            '    }',
            "    static final class Boxer implements ${iface} {",
            '        @Override',
            "        public ${box} apply(final ${item} n) {",
            "            return ${named};",
            '        }',
            '    }',
        ),
        'terminal' => $boxed{$box},
    );
}

for my $row (['Int', 'Integer'], ['Long', 'Long'], ['Double', 'Double']) {
    my ($from, $box) = @{$row};
    cell(
        'operation' => 'boxed', 'shape' => $from,
        'calls' => {'none' => '.boxed()'},
        'terminal' => $boxed{$box},
    );
}

cell(
    'operation' => 'asLongStream', 'shape' => 'Int',
    'calls' => {'none' => '.asLongStream()'},
    'terminal' => $shape{'Long'}{'terminal'},
);

for my $from ('Int', 'Long') {
    cell(
        'operation' => 'asDoubleStream', 'shape' => $from,
        'calls' => {'none' => '.asDoubleStream()'},
        'terminal' => $shape{'Double'}{'terminal'},
    );
}

# Which shape each operation is measured on when the argument shape varies.
# Measuring every argument on every stream shape would quadruple the run for
# an answer the rules already give in one place, so the argument dimension is
# read on the shape where the operation is most at home.
my %primary = (
    'map' => 'Stream', 'filter' => 'Stream', 'peek' => 'Stream',
    'dropWhile' => 'Stream', 'flatMap' => 'Stream', 'mapMulti' => 'Stream',
    'mapToInt' => 'Stream', 'mapToLong' => 'Stream',
    'mapToDouble' => 'Stream', 'mapToObj' => 'Int',
);

# The operations the JDK lets one write twice in a row, which are the only
# ones that can be measured against a copy of themselves. A conversion cannot:
# it leaves a stream that no longer has the method it just used.
my %alike = map { $_ => 1 } qw(
    map filter peek distinct skip dropWhile flatMap mapMulti
);

mkdir $dir or die "cannot create ${dir}: $!";
open(my $list, '>', $manifest) or die "cannot write ${manifest}: $!";

my $written = 0;
for my $cell (@cells) {
    my $operation = $cell->{'operation'};
    my $name = $cell->{'shape'};
    my @arguments = ('none');
    unless (exists $cell->{'calls'}{'none'}) {
        @arguments = ('lambda');
        push @arguments, 'capturing', 'methodref', 'object'
            if ($primary{$operation} || '') eq $name;
    }
    my @neighbours = ('mixed');
    push @neighbours, 'alike'
        if $alike{$operation} && ($primary{$operation} || 'Stream') eq $name;
    for my $side (@neighbours) {
        for my $argument (@arguments) {
            next if $side eq 'alike' && $argument !~ /^(lambda|none)$/;
        my $class = sprintf(
            '%s%s%s%s', ucfirst($operation), $name, ucfirst($argument),
            $side eq 'alike' ? 'Alike' : ''
        );
        $class =~ s/[^A-Za-z0-9]//g;
        my $neighbour = $side eq 'alike'
            ? $cell->{'calls'}{$argument}
            : $shape{$name}{$operation eq 'map' ? 'filter' : 'map'};
        my $terminal = $cell->{'terminal'} || $shape{$name}{'terminal'};
        my $members = $cell->{'members'} || '';
        $members =~ s/\bProbe\b/${class}/g;
        my $call = $cell->{'calls'}{$argument};
        $call =~ s/\bProbe\b/${class}/g;
        $neighbour =~ s/\bProbe\b/${class}/g;
        open(my $java, '>', "${dir}/${class}.java")
            or die "cannot write ${class}.java: $!";
        print {$java} <<"HEADER";
// SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
// SPDX-License-Identifier: MIT

// Generated by probes.pl. Do not edit: the file exists to be compiled,
// rewritten, and run twice, and the value it prints is the oracle of one
// cell of the coverage matrix.

package ${package};
HEADER
        print {$java} join("\n",
            '',
            'import java.util.function.*;',
            'import java.util.stream.*;',
            '',
            "public final class ${class} {",
            '    static final long[] TRACE = new long[1];',
            ($members eq '' ? () : ($members)),
            '    public static void main(final String[] args) {',
            sprintf(
                '        System.out.println("%s.pipe=" + %s.pipe(1));',
                $class, $class
            ),
            '    }',
            '    static String pipe(final int step) {',
            '        return String.valueOf(',
            "            ${shape{$name}{'source'}}",
            "                ${neighbour}",
            "                ${call}",
            "                ${terminal}",
            "        ) + \"/\" + ${class}.TRACE[0];",
            '    }',
            '}',
            '',
        ), '';
        close $java;
        printf {$list} "%s %s %s %s %s\n",
            $class, $operation, $name, $argument, $side;
        $written += 1;
        }
    }
}

close $list;
print "${written}\n";
