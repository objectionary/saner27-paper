#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# One differential trial: compile the random program of this run with javac,
# which is the first check, since a program that does not compile is not a
# program; run every class of it and keep the values they print; rewrite the
# same classes through Hone; run them again; and compare the two outputs value
# by value. A rewritten class the JVM refuses to load is a result of the
# experiment and not a broken harness, so it is counted and named rather than
# raising an error, while the same failure on the baseline stops everything.
#
# The row written at the end reads "run,pipelines,values,operations,fused,
# before,after,mismatches,broken,seconds,faults", where "values" counts the
# printed values that could be compared, "before" and "after" count the stream
# operations the pipelines construct, "fused" counts the pipelines whose count
# Hone lowered, "broken" counts the rewritten classes that did not run, and
# "faults" counts what stopped them, as "Fault/reason:count" pairs, since the
# verifier gives a reason and each reason is a defect of its own.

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

# The classes of the program, in a fixed order, so that the two runs print
# their values in the same order:
classes() {
    ${FIND} target/classes/random -name 'P*.class' -printf '%f\n' \
        | ${SED} 's/\.class$//' | sort
}

# How many stream operations each pipeline constructs, named by its class,
# since every class holds one pipeline and they all name its method the same:
counts() {
    while read -r class; do
        operations "target/classes/random/${class}.class" \
            | awk -v c="${class}" '{ printf "%s.%s %s\n", c, $1, $2 }'
    done < <(classes) | sort
}

rm -rf src target
mkdir -p src/main/random outs "$(dirname "${csv}")"
cp "javas/${n}"/*.java src/main/random/

mvn --batch-mode --errors --fail-fast clean process-classes \
    "-Djvm.version=${JVM%%.*}"
: > "outs/${n}+base.txt"
while read -r class; do
    java -cp target/classes "random.${class}" >> "outs/${n}+base.txt"
done < <(classes)
counts > "outs/${n}+base.ops"

start=${SECONDS}
# Hone 0.31.0 made jeo verify every class it assembles, against a classpath
# that holds the module's own target/classes and nothing else, so a class
# touching any dependency is refused for a type the verifier cannot find
# rather than for anything wrong with it. The check is skipped here, which
# is what every earlier version of Hone did, and the harness makes a
# stronger one of its own by running what it rewrote:
mvn --update-snapshots --batch-mode --errors --fail-fast -Phone clean process-classes \
    "-Djvm.version=${JVM%%.*}" "-Dhone.version=${HONE_VERSION}" \
    "-Djeo.version=${JEO_VERSION}" "-Dphino.version=${PHINO_VERSION}" \
    "-Dhone.skip-verification=true"
seconds=$((SECONDS - start))
counts > "outs/${n}+hone.ops"

: > "outs/${n}+hone.txt"
: > "outs/${n}+hone.err"
: > "outs/${n}.broken"
while read -r class; do
    if ! java -cp target/classes "random.${class}" \
        >> "outs/${n}+hone.txt" 2> "outs/${n}.err"; then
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
            END { printf "%s/%s", f, why }' "outs/${n}.err")" >> "outs/${n}.broken"
        cat "outs/${n}.err" >> "outs/${n}+hone.err"
    fi
done < <(classes)
rm -f "outs/${n}.err"

# Every line printed is "name=value", so the values are compared by name, and
# a value that the rewrite dropped counts as a mismatch too. The classes that
# never ran print nothing, so they are left out of the comparison and counted
# on their own instead:
mismatches=$(awk -v skip="$(awk '{ print $1 }' "outs/${n}.broken" | tr '\n' ' ')" '
    BEGIN { split(skip, s, " "); for (i in s) { if (s[i] != "") { bad[s[i]] = 1 } } }
    function key(t) { sub(/=.*/, "", t); return t }
    function value(t) { sub(/^[^=]*=/, "", t); return t }
    function cls(t) { t = key(t); sub(/\..*/, "", t); return t }
    NR == FNR { if (!(cls($0) in bad)) { v[key($0)] = value($0) } ; next }
    { k = key($0)
      if (!(k in v) || v[k] != value($0)) { n++ }
      delete v[k] }
    END { for (k in v) { n++ } ; print n + 0 }' \
    "outs/${n}+base.txt" "outs/${n}+hone.txt")

pipelines=$(classes | ${GREP} -c .)
broken=$(${GREP} -c . "outs/${n}.broken" || true)
values=$(awk -v b="${broken}" 'END { print NR - 2 * b }' "outs/${n}+base.txt")
covered=$(${GREP} -c . "javas/${n}.ops")
fused=$(join "outs/${n}+base.ops" "outs/${n}+hone.ops" \
    | awk '$1 ~ /\.pipe$/ && $3 < $2' | ${GREP} -c . || true)
before=$(awk '$1 ~ /\.pipe$/ { s += $2 } END { print s + 0 }' "outs/${n}+base.ops")
after=$(awk '$1 ~ /\.pipe$/ { s += $2 } END { print s + 0 }' "outs/${n}+hone.ops")
faults=$(awk '{ print $2 }' "outs/${n}.broken" | sort | uniq -c \
    | awk '{ printf "%s%s:%d", (i++ ? ";" : ""), $2, $1 }')

${PRINTF} '%s,%d,%d,%d,%d,%d,%d,%d,%d,%d,%s\n' \
    "${n}" "${pipelines}" "${values}" "${covered}" "${fused}" \
    "${before}" "${after}" "${mismatches}" "${broken}" "${seconds}" \
    "${faults:--}" > "${csv}"

echo "Program ${n}: ${pipelines} pipelines, ${fused} fused, ${before} to ${after} operations, ${broken} broken, ${mismatches} mismatches"
