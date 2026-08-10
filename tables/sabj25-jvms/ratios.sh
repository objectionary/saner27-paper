#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# The shared knowledge of the benchmark table: which JVMs are under test,
# which benchmarks consist mostly of fusible per-item operations, which
# flags give the just-in-time compiler its best chance against fusion,
# how an inlining log turns into a digest, how the stream operations of a
# benchmark are counted in its bytecode, and a function that prints
# every cell of the table as one line per benchmark and JVM pair,
# "bench jvm warm cold jit alloc halloc clo chi wlo whi", where "warm"
# and "cold" are the two ratios the table shows, "jit" is what the tuned
# flags bought the unfused baseline, "alloc" and "halloc" are the
# allocated bytes per operation before and after fusion, and the last
# four are the bootstrap interval bounds of the cold and the warm ratio;
# make-out.sh, make-hone.sh, make-quotes.sh, make-inlining.sh and
# check-claims.sh all source this.

fusible() {
    echo 'fold overhead sources stateless'
}

keys() {
    head -"${VENDORS:-1}" jvms.txt | awk 'NF {print $4 "-" $2}'
}

labels() {
    head -"${VENDORS:-1}" jvms.txt | awk 'NF {print $1}'
}

tuned() {
    echo '-XX:TypeProfileWidth=8 -XX:MaxInlineLevel=24 -XX:FreqInlineSize=525 -XX:InlineSmallCode=5000'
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

# How many intermediate stream operations each method of the given class
# file constructs, one "method count" line each. A pipeline stage compiles
# to an interface call on a java.util.stream interface that returns
# another stream, which is what we count; the methods that only
# reconfigure the stream it is called on construct no stage and are
# skipped. Operations nested inside lambdas stay with the synthetic method
# that holds them, on both sides of the comparison.
operations() {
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
            n[method]++
        }
        END { for (m in n) { printf "%s %d\n", m, n[m] } }
    ' | sort
}

# How many intermediate stream operations the given benchmark constructs,
# from the operation counts of the first JVM under test.
stages() {
    local file
    file=$(digested "$1") || exit 1
    awk -v b="$2" '$1 == b { printf "%d", $2 }' "${file}"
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
            alloc halloc clo chi wlo whi; do
            awk -v bench="${bench}" -v jvm="${names[i]}" \
                -v warm="${thopt}" -v wbase="${tms}" \
                -v cold="${chopt}" -v cbase="${cms}" \
                -v stock="${ms}" \
                -v alloc="${alloc}" -v halloc="${halloc}" \
                -v clo="${clo}" -v chi="${chi}" -v wlo="${wlo}" -v whi="${whi}" \
                'BEGIN {
                    if (wbase > 0 && cbase > 0 && stock > 0) {
                        printf "%s %s %.6f %.6f %.6f %.1f %.1f %.6f %.6f %.6f %.6f\n", \
                            bench, jvm, warm / wbase, cold / cbase, wbase / stock, \
                            alloc, halloc, clo, chi, wlo, whi
                    }
                }'
        done < "csvs/${vms[i]}.csv"
    done
}
