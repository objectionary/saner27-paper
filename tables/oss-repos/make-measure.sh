#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

n=$(basename "${csv}")
n=${n%.*}
slug=$(echo "${n}" | cut -f2 -d'+')

repo=""
sha=""
extra=""
while read -r r s x; do
    [ -z "${r}" ] && continue
    if [ "$(echo "${r}" | ${SED} 's:/:_:g')" = "${slug}" ]; then
        repo="${r}"
        sha="${s}"
        extra="${x}"
        break
    fi
done < projects.txt
test -n "${repo}" || { echo "No repository for slug ${slug} in projects.txt"; exit 1; }

# shellcheck disable=SC1091
source ../sdk-use.sh "${JVM}"

mkdir -p "$(dirname "${csv}")"
work="work/${slug}"
rm -rf "${work}"
mkdir -p "${work}"
git -C "${work}" init -q
git -C "${work}" remote add origin "https://github.com/${repo}.git"
git -C "${work}" fetch --depth 1 -q origin "${sha}"
git -C "${work}" checkout -q FETCH_HEAD
echo "checked out ${repo} at ${sha}"

timeout=$(command -v gtimeout || command -v timeout || echo '')
budget=2400
# This non-empty argLine serves three purposes. It neutralizes JaCoCo's late
# @{argLine} placeholder, which the timing runs (initialize surefire:test) would
# otherwise leave literal, because JaCoCo prepare-agent binds to
# process-test-classes and is never reached there. It also re-opens the java.base
# packages that reflection-heavy suites (e.g. commons-lang ToStringBuilder and
# EqualsBuilder) read on JDK 25, which strongly encapsulates them by default;
# without this, our CLI override would strip the --add-opens the projects declare.
# Finally, it pins the heap of the forked test JVM, which otherwise defaults to a
# quarter of the machine's memory and makes the outcome of a suite depend on how
# large the machine is: mybatis-3 asserts that its SoftCache drops entries under
# pressure, and its three million arrays of five kilobytes fit whole in the 15Gb
# a 61Gb host grants, so nothing was ever dropped and the suite failed. The same
# ceiling holds for the runs before and after fusion, so the ratio the paper
# quotes is unaffected, while two machines of different sizes now agree.
argline="-Xmx4g --add-opens java.base/java.lang=ALL-UNNAMED --add-opens java.base/java.lang.reflect=ALL-UNNAMED --add-opens java.base/java.util=ALL-UNNAMED --add-opens java.base/java.util.concurrent=ALL-UNNAMED --add-opens java.base/java.util.concurrent.atomic=ALL-UNNAMED --add-opens java.base/java.time=ALL-UNNAMED --add-opens java.base/java.time.chrono=ALL-UNNAMED -Xshare:off"
# The fused code calls mapMulti(), which JDK 16 introduced, so Hone leaves out
# every class older than that, and nine of the ten repositories release Java 8
# or 11 bytecode: Hone rewrote none of their classes, and their suites
# tested bytecode it had never touched. The main classes of every repository
# are therefore compiled for Java 17, which the paper states, since the classes
# it runs are then not the ones the project releases. The tests keep the level
# their project gives them, through the "testRelease" flag of "projects.txt",
# since Hone never reads them and a newer API breaks some of them: commons-io
# passes null to FileSystems.newFileSystem(), which Java 13 overloaded.
# The same field skips, through "-Dtest", the suites of mybatis-dynamic-sql
# that start MariaDB, MySQL, and PostgreSQL through Testcontainers, since the
# container that runs this harness has no Docker of its own to start them in.
flags=(--batch-mode --errors -ntp -Dlicense.skip -Drat.skip -Dspotbugs.skip -Dcheckstyle.skip -Dpmd.skip -Denforcer.skip -Dmaven.compiler.release=17 "-DargLine=${argline}")
# A Maven plugin says what it has to say at INFO, and "-q" keeps INFO off the
# output, which is all the builds below need. The rewrite further down needs
# the opposite, since the class it gave up on is named there and nowhere else,
# so the quietness is held apart from the rest of the flags:
hush=(-q)

if [ -n "${extra}" ]; then
    read -r -a words <<< "${extra}"
    flags+=("${words[@]}")
    echo "extra Maven flags for ${repo}: ${extra}"
fi

# A third of these suites assert that the operating system refuses something:
# a write to a file that is not writable, a delete of what the owner alone may
# delete. Root is refused nothing, so under Docker those suites failed before
# Hone was ever involved, and the harness had no ratio to quote for them. Every
# Maven call therefore drops to an unprivileged user, keeping a repository of
# its own inside the cached volume, since the artifacts root leaves there are
# writable by root alone. Outside the container the build is unprivileged
# already, and nothing here changes it:
guest=()
if [ "$(id -u)" -eq 0 ] && command -v runuser >/dev/null 2>&1 && id builder >/dev/null 2>&1; then
    cache="${HOME}/.m2/builder"
    mkdir -p "${cache}"
    chown builder:builder "${cache}"
    chown -R builder:builder "${work}"
    guest=(runuser -u builder -- env "HOME=/home/builder" "JAVA_HOME=${JAVA_HOME}" "PATH=${PATH}")
    flags+=("-Dmaven.repo.local=${cache}")
    echo "Maven runs as builder, since root passes the tests that assert denial"
fi

now() {
    perl -MTime::HiRes=time -E 'printf("%.3f\n", time)'
}

mvnt() {
    local rc=0
    if [ -n "${timeout}" ]; then
        "${timeout}" "${budget}" "${guest[@]}" mvn "${hush[@]}" "${flags[@]}" "$@" || rc=$?
    else
        "${guest[@]}" mvn "${hush[@]}" "${flags[@]}" "$@" || rc=$?
    fi
    return "${rc}"
}

loc=""
if command -v cloc >/dev/null 2>&1; then
    loc=$(cloc --quiet --csv --include-lang=Java "${work}" 2>/dev/null | awk -F',' '$2=="Java"{print $5; exit}')
fi
loc=${loc:-$(${FIND} "${work}" -name '*.java' -not -path '*/target/*' -print0 | xargs -0 cat 2>/dev/null | wc -l | tr -d ' ' || true)}
loc=${loc:-0}
echo "Java lines of code in ${repo}: ${loc}"

count_classes() {
    ${FIND} "${work}" -type f -path '*/target/classes/*.class' | wc -l | tr -d ' '
}

count_streams() {
    ${FIND} "${work}" -type f -path '*/target/classes/*.class' \
        -exec "${GREP}" -lE 'java/util/stream/(Int|Long|Double)?Stream' {} + 2>/dev/null \
        | wc -l | tr -d ' '
}

count_legacy() {
    ${FIND} "${work}" -type f -path '*/target/classes/*.class' -print0 \
        | xargs -0 -n 1 od -An -j 6 -N 2 -t u1 2>/dev/null \
        | awk 'NF == 2 && $1 * 256 + $2 < 60' | wc -l | tr -d ' '
}

count_optimized() {
    local total=0 cls
    while IFS= read -r cls; do
        "${GREP}" -qE 'java/util/stream/(Int|Long|Double)?Stream' "${cls}" 2>/dev/null || continue
        total=$(( total + 1 ))
    done < <(
        ${FIND} "${work}" -type f -path '*/target/hone/phi-optimized/*' -name '*.phi*' \
            | ${SED} \
                -e 's/\.[0-9][0-9]*$//' \
                -e 's:/target/hone/phi-optimized/:/target/classes-before-hone/:' \
                -e 's/\.phi$/.class/' \
            | sort -u
    )
    echo "${total}"
}

ops() {
    local n
    n=$(javap -p -c "$1" 2>/dev/null | "${GREP}" -cE '^[[:space:]]+[0-9]+:[[:space:]]') || n=0
    echo "${n:-0}"
}

count_ops() {
    local before=0 after=0 src dst
    while IFS= read -r src; do
        "${GREP}" -qE 'java/util/stream/(Int|Long|Double)?Stream' "${src}" 2>/dev/null || continue
        dst=$(echo "${src}" | ${SED} 's:/target/classes-before-hone/:/target/classes/:')
        before=$(( before + $(ops "${src}") ))
        [ -f "${dst}" ] && after=$(( after + $(ops "${dst}") ))
    done < <(
        ${FIND} "${work}" -type f -path '*/target/hone/phi-optimized/*' -name '*.phi*' \
            | ${SED} \
                -e 's/\.[0-9][0-9]*$//' \
                -e 's:/target/hone/phi-optimized/:/target/classes-before-hone/:' \
                -e 's/\.phi$/.class/' \
            | sort -u
    )
    echo "${before} ${after}"
}

rc=0
mvnt -f "${work}" test || rc=$?
streams=$(count_streams || true)
streams=${streams:-0}
echo "classes referencing java.util.stream in ${repo}: ${streams}"
echo "classes of ${repo} compiled below Java 16, which Hone leaves out: $(count_legacy || true)"
if [ "${rc}" -ne 0 ]; then
    ${PRINTF} '%s,%s,%s,0,%s,0,0,0,0,fail,skipped,0,0,0,0,0\n' "${repo}" "${sha}" "${loc}" "${streams}" > "${csv}"
    rm -rf "${work}"
    exit 0
fi

# The build above populated the local Maven repository, so this one recompiles
# every class of the project without downloading anything, which is the compile
# time that the Hone goals below are then measured against.
cstart=$(now)
mvnt -f "${work}" clean test-compile || echo "failed to recompile ${repo}"
compile=$(perl -E "say $(now) - ${cstart}")
echo "recompiled ${repo} from scratch in ${compile}s"

# Each timed suite is preceded by an untimed one, so both are measured against
# the same warm file system cache and the same resolved surefire providers.
# Only the after-fusion side used to get that warm-up, and the before-fusion
# side paid for the caches the after-fusion side then reused, which moved the
# ratio the paper quotes in the rewrite's favour.
mvnt -f "${work}" initialize surefire:test || true
start=$(now)
rc=0
mvnt -f "${work}" initialize surefire:test || rc=$?
before=$(perl -E "say $(now) - ${start}")
if [ "${rc}" -ne 0 ]; then
    ${PRINTF} '%s,%s,%s,0,%s,0,%s,0,0,fail,skipped,0,0,%s,0,0\n' \
        "${repo}" "${sha}" "${loc}" "${streams}" "${before}" "${compile}" > "${csv}"
    rm -rf "${work}"
    exit 0
fi
classes=$(count_classes || true)
classes=${classes:-0}
echo "tests of ${repo} passed before fusion in ${before}s, ${classes} classes compiled"

hstart=$(now)
mvnt --update-snapshots -f "${work}" \
    "org.eolang:hone-maven-plugin:${HONE_VERSION}:pull" \
    "-Dhone.phino-version=${PHINO_VERSION}" \
    "-Dhone.jeo-version=${JEO_VERSION}" || echo "failed to pull the Hone image for ${repo}"
# Hone's default grep-in already restricts the slow PHINO round-trip to classes
# that call a fusible java.util.stream method; the per-file timeout skips any
# single class PHINO cannot finish in time, leaving the rest of the repo intact.
# Force Docker: Hone 0.27.4 otherwise runs the rewrite script against a local
# phino, and that script needs GNU coreutils that macOS lacks (e.g. timeout).
# Hone 0.31.0 made jeo verify every class it assembles, against a classpath
# that holds the module's own target/classes and nothing else, so a class
# touching any dependency is refused for a type the verifier cannot find
# rather than for anything wrong with it. The check is skipped here, which
# is what every earlier version of Hone did, and the harness makes a
# stronger one of its own by running what it rewrote.
# A class the clock runs out on leaves no rewritten file behind, so it lowers
# "Edits" exactly as a class the rules never matched does, and the table alone
# cannot tell the two apart. The plugin names each one on its output, which is
# why this call alone runs loud and keeps what it printed: the names are
# counted below into a column of their own.
hush=()
log=$(mktemp)
hfails=0
while IFS= read -r -d '' cdir; do
    module=$(dirname "$(dirname "${cdir}")")
    echo "applying Hone in ${module}"
    mvnt --update-snapshots -f "${module}" \
        "org.eolang:hone-maven-plugin:${HONE_VERSION}:optimize" \
        "-Dhone.rules=streams/*" \
        "-Dhone.timeout=120" \
        "-Dhone.always-with-docker=false" \
        "-Dhone.phino-version=${PHINO_VERSION}" \
        "-Dhone.skip-verification=true" \
        "-Dhone.jeo-version=${JEO_VERSION}" 2>&1 | tee -a "${log}" || {
        hfails=$(( hfails + 1 ))
        echo "Hone failed in ${module} for ${repo}"
    }
done < <(${FIND} "${work}" -type d -path '*/target/classes' -print0)
hush=(-q)
expired=$("${GREP}" -cE 'Timeout in [0-9]+/[0-9]+ ' "${log}" || true)
rm -f "${log}"
hone=$(perl -E "say $(now) - ${hstart}")
edits=$(count_optimized || true)
edits=${edits:-0}
echo "Hone rewrote ${edits} stream-using classes of ${repo} in ${hone}s, failing in ${hfails} modules and giving up on ${expired} classes"
read -r opsbefore opsafter < <(count_ops || echo '0 0')
opsbefore=${opsbefore:-0}
opsafter=${opsafter:-0}
echo "bytecode ops of ${repo}: ${opsbefore} before fusion, ${opsafter} after"

mvnt -f "${work}" initialize surefire:test || true
start=$(now)
rc=0
mvnt -f "${work}" initialize surefire:test || rc=$?
after=$(perl -E "say $(now) - ${start}")
out=pass
[ "${rc}" -eq 0 ] || out=fail
${PRINTF} '%s,%s,%s,%s,%s,%s,%s,%s,%s,pass,%s,%s,%s,%s,%s,%s\n' \
    "${repo}" "${sha}" "${loc}" "${classes}" "${streams}" "${edits}" \
    "${before}" "${hone}" "${after}" "${out}" "${opsbefore}" "${opsafter}" \
    "${compile}" "${hfails}" "${expired}" > "${csv}"
rm -rf "${work}"
echo "tests of ${repo} ended ${out} after fusion in ${after}s"
