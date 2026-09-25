#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# The shared knowledge of the benchmark table: which JVMs are under test,
# which benchmarks fusion removed stream operations from, which
# flags give the just-in-time compiler its best chance against fusion,
# how an inlining log turns into a digest, and a function that prints
# every cell of the table as one line per benchmark and JVM pair,
# "bench jvm warm cold jit alloc halloc clo chi wlo whi int ilo ihi jerr",
# where "warm" and "cold" are the two ratios the table shows, "jit" is
# what the tuned flags bought the unfused baseline, "alloc" and "halloc"
# are the allocated bytes per operation before and after fusion, the next
# four are the bootstrap interval bounds of the cold and the warm ratio,
# and "int" is the ratio under "-Xint", where nothing is compiled, with
# its own interval; the cold regime compiles despite its single shot, so
# only "int" separates work removed from a compiler decision, and "jerr" is
# the widest error JMH reported inside a run of its own, as a share of the
# score beside it, which no interval here covers;
# make-out.sh, make-hone.sh, make-quotes.sh and check-claims.sh all source
# this. The bytecode operation counter it leans on is shared with the
# differential harness and lives one level up.

# shellcheck disable=SC1091
source ../functions.sh

# The benchmarks that fusion removed at least one stream operation from, in
# the bytecode of the first JVM under test, space-separated and sorted. The
# set is read off the operation counts rather than written down, since a set
# chosen by reading the code is one a reader can suspect of being chosen for
# the benchmarks that speed up, and every ratio the prose quotes for these
# benchmarks is taken over it. Only benchmark methods are counted, not the
# lambdas and the class that the counts list beside them.
fusible() {
    benches | while read -r bench; do
        [ "$(stages hones-calls "${bench}")" -lt "$(stages bases-calls "${bench}")" ] && echo "${bench}"
    done | paste -sd ' ' -
}

# The benchmarks whose stream operations Hone left exactly as javac emitted
# them, space-separated and sorted. A benchmark outside "fusible" is not
# necessarily one of these, since a rewrite that trades an operation for
# another, a lone "map" lifted into a "mapMulti", keeps the count and still
# changes what every item goes through.
untouched() {
    benches | while read -r bench; do
        [ "$(touched "${bench}")" -eq 0 ] && echo "${bench}"
    done | paste -sd ' ' -
}

# The benchmarks that Hone rewrote without removing any stream operation
# from, space-separated and sorted: every operation it replaced was traded
# for another, so they are in neither "fusible" nor "untouched".
lifted() {
    benches | while read -r bench; do
        [ "$(touched "${bench}")" -gt 0 ] \
            && [ "$(stages hones-calls "${bench}")" -ge "$(stages bases-calls "${bench}")" ] \
            && echo "${bench}"
    done | paste -sd ' ' -
}

# The benchmark methods the operation counts of the first JVM under test
# name, one per line, without the lambdas and the class listed beside them.
benches() {
    local file
    file=$(digested bases-calls) || exit 1
    awk '$1 !~ /[$.]/ { print $1 }' "${file}" | sort -u
}

# How many of the stream operations the given benchmark constructs before
# fusion are gone from it afterwards, replaced or removed, counted name by
# name in the bytecode of the first JVM under test: five "map" calls that
# became five "mapMulti" calls are five touched operations, although the
# count of operations stays where it was.
touched() {
    local base fused
    base=$(digested bases-calls) || exit 1
    fused=$(digested hones-calls) || exit 1
    awk -v b="$1" '
        $1 != b { next }
        NR == FNR { n[$2] += $3; next }
        { n[$2] -= $3 }
        END { for (o in n) { if (n[o] > 0) { t += n[o] } } printf "%d", t }
    ' "${base}" "${fused}"
}

keys() {
    head -"${VENDORS:-1}" jvms.txt | awk 'NF {print $4 "-" $2}'
}

labels() {
    head -"${VENDORS:-1}" jvms.txt | awk 'NF {print $1}'
}

# The just-in-time compiler that brings the named JVM to its steady state,
# where the name is the SDKMAN identifier of the build, as "keys" prints it.
# GraalVM tops out in Graal and every other build in C2, so the count of
# columns in the table is not a count of optimizers, which is what "span" in
# make-quotes.sh renders for the prose. Keyed off the same suffix as "tuned"
# below, since it is the suffix that decides which compiler runs.
compiler() {
    case "$1" in
        *-graal)
            echo 'Graal'
            ;;
        *)
            echo 'C2'
            ;;
    esac
}

# The flags that give the just-in-time compiler of the named JVM its best
# chance against fusion, where the name is the SDKMAN identifier of the
# build, as "keys" prints it. The receiver profile is recorded by the
# interpreter and read by whichever compiler runs, so that flag is shared;
# the inlining budgets are not. GraalVM compiles with Graal rather than C2
# and accepts "-XX:MaxInlineLevel" and its two neighbours in silence while
# acting on none of them, so one list for every vendor left that column
# stock while the text called every column tuned. Graal refuses to start on
# an option it does not know, so a name that goes stale here stops the run
# instead of quietly measuring an untuned JVM.
tuned() {
    case "$1" in
        *-graal)
            echo '-XX:TypeProfileWidth=8 -Djdk.graal.MaximumInliningSize=600 -Djdk.graal.TrivialInliningSize=20 -Djdk.graal.TuneInlinerExploration=1.0 -Djdk.graal.TypicalGraphSize=6500'
            ;;
        *)
            echo '-XX:TypeProfileWidth=8 -XX:MaxInlineLevel=24 -XX:FreqInlineSize=525 -XX:InlineSmallCode=5000'
            ;;
    esac
}

# Turns a PrintInlining log into a histogram of the decisions the
# compiler made at the stream call sites of the benchmark, most frequent
# first, one "count decision" line each, plus one synthetic line
# counting the call sites whose receiver profile was split between
# several types, which is the profile pollution the paper claims.
digest() {
    local log=$1
    if [ -z "${log}" ] || [ ! -e "${log}" ]; then
        echo '0 split receiver profile'
        return
    fi
    (
        { ${GREP} -hoE 'java\.util\.stream\.[A-Za-z0-9_$]+::[A-Za-z0-9_$]+ \([0-9]+ bytes\) +(failed to inline: [a-z'\'' ]+|inline \(hot\))' "${log}" || true; } \
            | ${SED} -E 's/ {2,}/ /g' \
            | sort | uniq -c
        { ${GREP} -hoE 'TypeProfile \([0-9]+/[0-9]+ counts\)' "${log}" || true; } \
            | ${SED} -E 's|[^(]*\(([0-9]+)/([0-9]+).*|\1 \2|' \
            | awk '$1 != $2 { n++ } END { printf "%d split receiver profile\n", n + 0 }'
    ) | sort -rn
}

# The digest of the first JVM under test, from the given directory of
# digests, which is the JVM the paper quotes.
digested() {
    local found
    found=$(${FIND} "$1" -name "*+$(keys | head -1).txt" | sort | head -1)
    if [ -z "${found}" ]; then
        echo "no digest in $1 for the first JVM under test" >&2
        exit 1
    fi
    ${PRINTF} '%s' "${found}"
}

# How many intermediate stream operations the given benchmark constructs,
# from the operation counts of the first JVM under test, summed over their
# names.
stages() {
    local file
    file=$(digested "$1") || exit 1
    awk -v b="$2" '$1 == b { n += $3; f = 1 } END { if (f) { printf "%d", n } }' "${file}"
}

# How many times the compiler refused to inline the generic per-item
# sink dispatch, which every stage of an unfused pipeline goes through.
failures() {
    awk '/Sink::accept/ && /failed to inline/ { n += $1 } END { printf "%d", n + 0 }' \
        "$(digested "$1")"
}

# How many times the compiler refused to inline the consumer through
# which a fused body reaches its downstream, the one dispatch that fusion
# leaves in place of the sink hops it removes.
relays() {
    awk '/MapMultiConsumer::accept/ && /failed to inline/ { n += $1 } END { printf "%d", n + 0 }' \
        "$(digested "$1")"
}

# How many refusals to inline the compiler reported at the stream call
# sites altogether, which is the total that rises even as the refusals at
# the sink dispatch fall.
declines() {
    awk '/failed to inline/ { n += $1 } END { printf "%d", n + 0 }' \
        "$(digested "$1")"
}

# How many stream call sites saw their receiver profile split between
# several types, which is the profile pollution the paper claims.
splits() {
    awk '/split receiver profile/ { printf "%d", $1 }' "$(digested "$1")"
}

ratios() {
    local vms=()
    local names=()
    local ln
    while IFS= read -r ln; do
        vms+=("${ln}")
    done < <(keys)
    while IFS= read -r ln; do
        names+=("${ln}")
    done < <(labels)
    local i
    for ((i = 0; i < ${#vms[@]}; i++)); do
        while IFS=, read -r bench ms _ _ _ cms _ chopt _ tms _ thopt _ \
            alloc halloc clo chi wlo whi ims _ ihopt _ ilo ihi jerr; do
            awk -v bench="${bench}" -v jvm="${names[i]}" \
                -v warm="${thopt}" -v wbase="${tms}" \
                -v cold="${chopt}" -v cbase="${cms}" \
                -v stock="${ms}" \
                -v alloc="${alloc}" -v halloc="${halloc}" \
                -v clo="${clo}" -v chi="${chi}" -v wlo="${wlo}" -v whi="${whi}" \
                -v inter="${ihopt}" -v ibase="${ims}" \
                -v ilo="${ilo}" -v ihi="${ihi}" -v jerr="${jerr}" \
                'BEGIN {
                    if (wbase > 0 && cbase > 0 && stock > 0) {
                        printf "%s %s %.6f %.6f %.6f %.1f %.1f %.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f\n", \
                            bench, jvm, warm / wbase, cold / cbase, wbase / stock, \
                            alloc, halloc, clo, chi, wlo, whi, \
                            (ibase > 0 ? inter / ibase : 0), ilo, ihi, jerr
                    }
                }'
        done < "csvs/${vms[i]}.csv"
    done
}
