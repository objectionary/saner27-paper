# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Decide one row of the coverage matrix per probe, from the operation count and
# the printed value together, so that a collapse which changes what the
# pipeline says is never read as coverage. Six files arrive as variables and
# nothing is read from stdin: "cells" is the manifest of probes, "ops" pairs
# the counts before and after the rewrite, "base" and "hone" hold what each
# probe printed on either side of it, "broken" names the probes that stopped
# running, and "rejected" the ones the rewriter refused to read.

function tabulate(file, into,   line, f) {
    while ((getline line < file) > 0) {
        split(line, f, " ")
        into[f[1]] = f[2]
    }
    close(file)
}

function printed(file, into,   line, f) {
    while ((getline line < file) > 0) {
        split(line, f, "=")
        into[substr(f[1], 1, index(f[1], ".") - 1)] = f[2]
    }
    close(file)
}

BEGIN {
    tabulate(broken, why)
    printed(base, was)
    printed(hone, now)
    while ((getline line < rejected) > 0) {
        refused[line] = 1
    }
    close(rejected)
    while ((getline line < ops) > 0) {
        split(line, f, " ")
        before[f[1]] = f[2]
        after[f[1]] = f[3]
    }
    close(ops)
    while ((getline line < cells) > 0) {
        split(line, f, " ")
        verdict = "intact"
        if (f[1] in refused) {
            verdict = "rejected"
        } else if (f[1] in why) {
            verdict = "broken/" why[f[1]]
        } else if (was[f[1]] != now[f[1]]) {
            verdict = "changed"
        } else if (after[f[1]] < before[f[1]]) {
            verdict = "fused"
        }
        printf "%s,%s,%s,%s,%s,%d,%d,%s\n", f[1], f[2], f[3], f[4], f[5], \
            before[f[1]], after[f[1]], verdict
    }
    close(cells)
}
