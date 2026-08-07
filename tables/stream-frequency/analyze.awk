# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Read a "javap -p -c" dump on stdin and report, per method, the fusible chains
# of stream operations and, corpus-wide, how often each operation occurs. A
# chain is a maximal run of two or more adjacent sink-free operations, following
# the paper's taxonomy: sink-bound operations (limit, takeWhile, sorted, gather),
# terminals, and sources split a pipeline into independently fused segments. A
# chain counts as "prior-eligible" when previous map/filter-only fusion could
# already collapse two adjacent operations inside it; otherwise it is fusible
# only by our sink-free extension.

BEGIN {
    split("map filter mapToInt mapToLong mapToDouble mapToObj peek flatMap " \
          "flatMapToInt flatMapToLong flatMapToDouble mapMulti mapMultiToInt " \
          "mapMultiToLong mapMultiToDouble boxed asLongStream asDoubleStream " \
          "distinct skip dropWhile", w, " ");
    for (i in w) sinkfree[w[i]] = 1;
    split("distinct skip dropWhile", w, " ");
    for (i in w) stateful[w[i]] = 1;
    split("map filter", w, " ");
    for (i in w) prior[w[i]] = 1;
    split("limit takeWhile sorted gather", w, " ");
    for (i in w) sinkbound[w[i]] = 1;
    n = 0;
}

# A new method body flushes whatever run was open in the previous one.
/^[ \t]+Code:/ { flush(); next }

# An invocation whose owner is a java.util.stream.*Stream interface or class.
/\/\/ (InterfaceMethod|Method) java\/util\/stream\/(Int|Long|Double)?Stream\.[A-Za-z]/ {
    op = $0;
    sub(/.*Stream\./, "", op);
    sub(/:.*/, "", op);
    if (op in sinkfree) {
        run[++n] = op;
        sinkfreeops++;
        if (!(op in prior)) beyondops++;
        tally(op);
    } else if (op in sinkbound) {
        flush();
        tally(op);
    } else {
        flush();
    }
    next
}

# Any other invocation that returns a stream is a source; it starts a pipeline.
/\/\/ (InterfaceMethod|Method) .*\)L?java\/util\/stream\/(Int|Long|Double)?Stream;/ {
    flush();
    next
}

END {
    flush();
    printf "SUMMARY intops=%d sinkfree=%d beyond=%d chains=%d prior=%d ext=%d\n", \
        sinkfreeops + boundops, sinkfreeops, beyondops, chains, priorchains, extchains;
    for (o in count) printf "OP %s %s %d\n", o, category(o), count[o];
}

function tally(o) {
    count[o]++;
    if (o in sinkbound) boundops++;
}

function category(o) {
    if (o in prior) return "prior";
    if (o in stateful) return "stateful";
    if (o in sinkfree) return "stateless";
    return "sinkbound";
}

# Close the current run: a run of two or more sink-free operations is one
# fusible chain, classified by whether prior map/filter fusion reaches into it.
function flush(   i, prioreligible) {
    if (n >= 2) {
        chains++;
        prioreligible = 0;
        for (i = 1; i < n; i++)
            if ((run[i] in prior) && (run[i + 1] in prior)) { prioreligible = 1; break }
        if (prioreligible) priorchains++; else extchains++;
    }
    n = 0;
}
