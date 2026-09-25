#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# Number to word
numeral() {
    words=(zero one two three four five six seven eight nine ten eleven twelve)
    local n=$1
    if [ "${n}" -gt 12 ]; then
        ${PRINTF} '%d' "${n}"
    else
        ${PRINTF} '%s' "${words[n]}"
    fi
}

# Noun agreed with a count, since the smoke build leaves every knob at one
# and a sentence that reads "the 1 suite runs" betrays the number as generated.
noun() {
    if [ "$1" -eq 1 ]; then
        ${PRINTF} '%s' "$2"
    else
        ${PRINTF} '%s' "$3"
    fi
}

# Print percents.
per() {
    local float="$1"
    local digits="$2"
    if [ -z "${digits}" ]; then
        if [ -n "${COMPACT}" ]; then
            digits=1
        else
            digits=2
        fi
    fi
    ${PRINTF} "%0.${digits}f\\\\%%" "${float}"
}

# Print float number in three different colors, depending on the value.
ratio() {
    local float="$1"
    local digits="$2"
    if [ -z "${digits}" ]; then
        if [ -n "${COMPACT}" ]; then
            digits=2
        else
            digits=3
        fi
    fi
    t=$(${PRINTF} "%0.${digits}f" "${float}")
    if awk "BEGIN {exit !(${float} > 1.25)}"; then
        tex=$(${PRINTF} '\\textcolor{DarkRed}{%s}' "${t}")
    elif awk "BEGIN {exit !(${float} < 0.75)}"; then
        tex=$(${PRINTF} '\\textcolor{DarkGreen}{%s}' "${t}")
    else
        tex=$(${PRINTF} '%s' "${t}")
    fi
    ${PRINTF} '%s' "${tex}"
}

# Takes array and returns its average.
average() {
    local a=("$@")
    if [ "${#a[@]}" -eq 0 ]; then
        echo "The array provided to average() is empty"
        exit 1
    fi
    local s=0
    for n in "${a[@]}"; do
        s=$(perl -E "say ${s} + ${n}")
    done
    perl -E "say ${s} / ${#a[@]}"
}

# Takes two space-separated lists of per-run scores, before and after the
# optimization, and prints the 95% percentile bootstrap interval of the
# ratio of their means, as "low high". Both lists are resampled with
# replacement ten thousand times from a fixed seed, so the same data always
# yields the same interval.
interval() {
    if [ -z "$1" ] || [ -z "$2" ]; then
        echo "The lists provided to interval() are empty"
        exit 1
    fi
    perl -E '
        srand(7);
        my @base = split " ", $ARGV[0];
        my @hone = split " ", $ARGV[1];
        my @ratios;
        for (1 .. 10000) {
            my ($low, $high) = (0, 0);
            $low += $base[int rand @base] for @base;
            $high += $hone[int rand @hone] for @hone;
            die "interval() got a non-positive baseline mean\n" if $low <= 0;
            push @ratios, ($high / @hone) / ($low / @base);
        }
        @ratios = sort { $a <=> $b } @ratios;
        say sprintf "%f %f", $ratios[250], $ratios[9750];
    ' "$1" "$2"
}

# Takes two space-separated lists of equal length, the numerators and the
# denominators of one sampled cluster each, and prints the 95% percentile
# bootstrap interval of the ratio of their sums, as "low high". The clusters
# are resampled, not the events inside them, because a cluster is what the
# study sampled and the events it holds are not independent of one another.
# Ten thousand resamples from a fixed seed, so the same data always yields
# the same interval.
clustered() {
    if [ -z "$1" ] || [ -z "$2" ]; then
        echo "The lists provided to clustered() are empty"
        exit 1
    fi
    perl -E '
        srand(7);
        my @num = split " ", $ARGV[0];
        my @den = split " ", $ARGV[1];
        die "clustered() got lists of unequal length\n" if @num != @den;
        my @shares;
        for (1 .. 10000) {
            my ($a, $b) = (0, 0);
            for (1 .. @num) {
                my $i = int rand @num;
                $a += $num[$i];
                $b += $den[$i];
            }
            push @shares, $a / $b if $b > 0;
        }
        die "clustered() found no cluster with a positive denominator\n" unless @shares;
        @shares = sort { $a <=> $b } @shares;
        say sprintf "%f %f", $shares[int(0.025 * @shares)], $shares[int(0.975 * @shares)];
    ' "$1" "$2"
}

# Print the half-width of a confidence interval around a ratio, taking the
# wider of the two sides, since a bootstrap interval is not symmetric, and
# carrying as many digits as the ratio it stands beside.
band() {
    local digits
    if [ -n "${COMPACT}" ]; then
        digits=2
    else
        digits=3
    fi
    local wide
    wide=$(perl -E '
        my ($ratio, $low, $high) = @ARGV;
        say(($high - $ratio) > ($ratio - $low) ? $high - $ratio : $ratio - $low);
    ' "$1" "$2" "$3")
    ${PRINTF} "%0.${digits}f" "${wide}" | ${SED} 's/^0\././'
}

# Takes array and returns its RSD (Relative Standard Deviation), in percentages.
rsd() {
    local a=("$@")
    if [ "${#a[@]}" -eq 0 ]; then
        echo "The array provided to rsd() is empty"
        exit 1
    fi
    local n=${#a[@]}
    local sum=0
    for x in "${a[@]}"; do
        sum=$(perl -E "say ${sum} + ${x}")
    done
    local mean
    mean=$(perl -E "say ${sum} / ${n}")
    local sq=0
    for x in "${a[@]}"; do
        sq=$(perl -E "say ${sq} + (${x} - ${mean}) * (${x} - ${mean})")
    done
    local variance
    variance=$(perl -E "say ${sq} / ${n}")
    local stddev
    stddev=$(perl -E "say sqrt(${variance})")
    perl -E "say ${stddev} / ${mean} * 100"
}

# Which intermediate stream operations each method of the given class file
# constructs, one "method operation count" line each. A pipeline stage
# compiles to an interface call on a java.util.stream interface that
# returns another stream, which is what we count; the methods that only
# reconfigure the stream it is called on construct no stage and are
# skipped. Operations nested inside lambdas stay with the synthetic method
# that holds them, on both sides of the comparison. The names are kept,
# since a rewrite that trades one operation for another leaves the count
# where it was and is visible only in them.
calls() {
    local class=$1
    if [ -z "${class}" ] || [ ! -e "${class}" ]; then
        echo "no class file at ${class} to count stream operations in" >&2
        exit 1
    fi
    javap -c -p "${class}" | awk '
        /^  [^ ].*\(.*;[ ]*$/ {
            method = $0
            sub(/\(.*/, "", method)
            sub(/.* /, "", method)
            next
        }
        method == "" { next }
        /invokeinterface/ && /InterfaceMethod java\/util\/stream\// && /\)Ljava\/util\/stream\// {
            op = $0
            sub(/.*java\/util\/stream\/[A-Za-z]+\./, "", op)
            sub(/:.*/, "", op)
            if (op ~ /^(parallel|sequential|unordered|onClose)$/) { next }
            n[method " " op]++
        }
        END { for (k in n) { printf "%s %d\n", k, n[k] } }
    ' | sort
}

# How many intermediate stream operations each method of the given class
# file constructs, one "method count" line each, summed over the names
# that "calls" lists.
operations() {
    local listed
    listed=$(calls "$1") || exit 1
    echo "${listed}" | awk 'NF { n[$1] += $3 } END { for (m in n) { printf "%s %d\n", m, n[m] } }' | sort
}
