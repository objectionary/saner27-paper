#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# One pass over the whole coverage matrix: compile every probe with javac,
# which is the first check, since a probe that does not compile asks no
# question; run them all and keep what they print; rewrite the same classes
# through Hone; count the operations again; and run them once more.
#
# Each probe constructs exactly two intermediate operations, a neighbour known
# to fuse and the operation under test, so the count after the rewrite decides
# the cell: one means the pair collapsed and the operation fuses there, two
# means it stayed intact. A probe that arrives with any other count is a defect
# of this harness rather than a finding, and stops the run.
#
# The value each probe prints is the oracle. A cell that fuses but prints
# something else has not fused, it has broken, and it is recorded that way
# instead of being counted as coverage.
#
# A probe the rewriter refuses to process at all fails the whole Maven run,
# which would leave the matrix with no cells rather than with one bad one. So
# the rewrite is attempted, the refused probes are read back out of what Maven
# printed, dropped from the sources, and the rewrite attempted again, until it
# goes through. Their cells are recorded as refused, since a shape the
# rewriter cannot read is an answer about coverage and not a broken harness.
#
# One row per cell is written to the CSV, as "class,operation,shape,argument,
# neighbour,before,after,verdict", where the verdict is one of "fused",
# "intact", "changed", "rejected", or a "broken/reason" naming what the JVM
# refused.

csv=$1

n=$(basename "${csv}")
n=${n%.*}

# shellcheck disable=SC1091
source ../functions.sh

if [ -e "${HOME}/.sdkman/bin/sdkman-init.sh" ] \
    && [ "$(basename "$(readlink "${HOME}/.sdkman/candidates/java/current" || true)")" != "${JVM}" ]; then
    # shellcheck disable=SC1091
    source ../sdk-use.sh "${JVM}"
fi

classes() {
    awk '{ print $1 }' "javas/${n}.cells"
}

# The probes still in the build: every one the rewriter has not refused. A
# refused probe has no class to count and no class to run, so everything
# downstream of the rewrite walks this list rather than the whole manifest.
surviving() {
    awk -v skip="$(tr '\n' ' ' < "outs/${n}.rejected")" '
        BEGIN {
            split(skip, list, " ")
            for (i in list) { if (list[i] != "") { out[list[i]] = 1 } }
        }
        !($1 in out) { print $1 }' "javas/${n}.cells"
}

# How many intermediate operations each probe's pipeline constructs, named by
# the class, since every class holds one pipeline in a method called "pipe":
counts() {
    while read -r class; do
        operations "target/classes/coverage/${class}.class" \
            | awk -v c="${class}" '$1 == "pipe" { print c, $2 }'
    done < <(surviving) | sort
}

# Run every probe, writing "class=value" lines for the ones that ran and
# "class reason" lines to the given file for the ones that did not:
harvest() {
    local out=$1 broken=$2
    : > "${out}"
    : > "${broken}"
    while read -r class; do
        if ! java -cp target/classes "coverage.${class}" >> "${out}" 2> "outs/${n}.err"; then
            ${PRINTF} '%s %s\n' "${class}" "$(awk '
                BEGIN { f = "failure"; why = "other" }
                f == "failure" && match($0, /[A-Za-z]+\.[A-Za-z.]*(Error|Exception)/) {
                    s = substr($0, RSTART, RLENGTH)
                    sub(/.*\./, "", s)
                    f = s
                }
                /max stack size/ { why = "stack" }
                /stackmap|stack map/ && why == "other" { why = "frames" }
                /not assignable/ && why == "other" { why = "types" }
                END { printf "%s/%s", f, why }' "outs/${n}.err")" >> "${broken}"
            cat "outs/${n}.err" >> "outs/${n}+hone.err"
        fi
    done < <(surviving)
    rm -f "outs/${n}.err"
}

rm -rf src target
mkdir -p src/main/coverage outs "$(dirname "${csv}")"
cp "javas/${n}"/*.java src/main/coverage/
: > "outs/${n}+hone.err"
: > "outs/${n}.rejected"

mvn --batch-mode --errors --fail-fast clean process-classes \
    "-Djvm.version=${JVM%%.*}"
counts > "outs/${n}+base.ops"
harvest "outs/${n}+base.txt" "outs/${n}+base.broken"
if [ -s "outs/${n}+base.broken" ]; then
    echo "probes that do not run before the rewrite are a defect of this harness:" >&2
    cat "outs/${n}+base.broken" >&2
    exit 1
fi
malformed=$(awk '$2 != 2 { printf "%s constructs %s operations, not two\n", $1, $2 }' \
    "outs/${n}+base.ops")
if [ -n "${malformed}" ]; then
    echo "every probe must construct exactly two operations:" >&2
    echo "${malformed}" >&2
    exit 1
fi

start=${SECONDS}
attempt=0
# Hone 0.31.0 made jeo verify every class it assembles, against a classpath
# that holds the module's own target/classes and nothing else, so a class
# touching any dependency is refused for a type the verifier cannot find
# rather than for anything wrong with it. The check is skipped here, which
# is what every earlier version of Hone did, and the harness makes a
# stronger one of its own by running what it rewrote:
until mvn --update-snapshots --batch-mode --errors --fail-fast -Phone clean process-classes \
    "-Djvm.version=${JVM%%.*}" "-Dhone.version=${HONE_VERSION}" \
    "-Djeo.version=${JEO_VERSION}" "-Dphino.version=${PHINO_VERSION}" \
    "-Dhone.skip-verification=true" \
    2>&1 | tee "outs/${n}.rewrite"; do
    refused=$(${GREP} -oE 'Failure \(exit code [0-9]+\) in [0-9]+/[0-9]+ [A-Za-z0-9_$]+\.xmir' \
        "outs/${n}.rewrite" | ${SED} 's/.* //; s/\$.*//; s/\.xmir$//' | sort -u)
    fresh=$(comm -13 <(sort -u "outs/${n}.rejected") <(echo "${refused}") | ${GREP} -c . || true)
    attempt=$((attempt + 1))
    if [ -z "${refused}" ] || [ "${fresh}" -eq 0 ] || [ "${attempt}" -gt 5 ]; then
        echo "the rewriter failed and named no probe this harness had not already dropped" >&2
        tail -40 "outs/${n}.rewrite" >&2
        exit 1
    fi
    echo "${refused}" >> "outs/${n}.rejected"
    sort -u -o "outs/${n}.rejected" "outs/${n}.rejected"
    echo "the rewriter refused $(${GREP} -c . "outs/${n}.rejected") probes, retrying without them"
    rm -rf src
    mkdir -p src/main/coverage
    while read -r class; do
        cp "javas/${n}/${class}.java" src/main/coverage/
    done < <(surviving)
done
seconds=$((SECONDS - start))
counts > "outs/${n}+hone.ops"
harvest "outs/${n}+hone.txt" "outs/${n}.broken"

# One row per cell, from the counts on either side of the rewrite and the
# values the probes printed, as verdicts.awk reads them:
join -j 1 -o '0,1.2,2.2' "outs/${n}+base.ops" "outs/${n}+hone.ops" \
    | sort > "outs/${n}.ops"
awk -v cells="javas/${n}.cells" -v ops="outs/${n}.ops" \
    -v base="outs/${n}+base.txt" -v hone="outs/${n}+hone.txt" \
    -v broken="outs/${n}.broken" -v rejected="outs/${n}.rejected" \
    -f verdicts.awk > "${csv}"

echo "Probed $(${GREP} -c . "${csv}") cells in ${seconds}s: $(awk -F, '
    { n[$8 ~ /^broken/ ? "broken" : $8]++ }
    END { for (v in n) { printf "%s%s=%d", (i++ ? ", " : ""), v, n[v] } }' "${csv}")"
