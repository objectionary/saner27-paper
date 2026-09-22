#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail
shopt -s nullglob

# This script guards the checkable claims the paper makes about the
# freshly generated tables:
#   RQ1 (sabj25-jvms) every benchmark fuses and stays within sane timing
#       bounds in both regimes; the paper claims correctness, not a
#       universal speedup, so the ratios are only bounded loosely; the
#       sentence-level claims of the results narrative are verified
#       separately, by check-claims.sh under the "ultimate" Make goal.
#   RQ2 (oss-repos) fusion adds no penalty to real test suites, so the test
#       time after fusion stays close to the time before it.
#   Streamliner rejects all twelve sabj25 benchmarks while still transforming
#       all nine of its own control benchmarks.
#   The differential experiment (random-pipelines) rewrote something, ran
#       something, and changed no value that it could compare.

fail() {
    echo "⚠️ $1"
    exit 1
}

sabj25=(tables/sabj25-jvms/csvs/*.csv)
[ "${#sabj25[@]}" -gt 0 ] || fail "no sabj25-jvms CSVs found, the build produced no benchmark data"
for csv in "${sabj25[@]}"; do
    awk -F',' -v f="${csv}" '
        NF != 26 { print "⚠️ " f " line " NR " has " NF " fields, expected 26"; bad=1; exit 1 }
        $2 <= 0 { print "⚠️ " f ": benchmark " $1 " has non-positive warm baseline time " $2; bad=1; exit 1 }
        $4 <= 0 { print "⚠️ " f ": benchmark " $1 " has non-positive warm fused time " $4; bad=1; exit 1 }
        $6 <= 0 { print "⚠️ " f ": benchmark " $1 " has non-positive cold baseline time " $6; bad=1; exit 1 }
        $8 <= 0 { print "⚠️ " f ": benchmark " $1 " has non-positive cold fused time " $8; bad=1; exit 1 }
        $10 <= 0 { print "⚠️ " f ": benchmark " $1 " has non-positive tuned baseline time " $10; bad=1; exit 1 }
        $12 <= 0 { print "⚠️ " f ": benchmark " $1 " has non-positive tuned fused time " $12; bad=1; exit 1 }
        $14 <= 0 { print "⚠️ " f ": benchmark " $1 " allocates nothing before fusion, the gc profiler was off"; bad=1; exit 1 }
        $15 <= 0 { print "⚠️ " f ": benchmark " $1 " allocates nothing after fusion, the gc profiler was off"; bad=1; exit 1 }
        $3 < 0 || $3 >= 50 { print "⚠️ " f ": benchmark " $1 " warm baseline RSD " $3 " is outside [0,50)"; bad=1; exit 1 }
        $5 < 0 || $5 >= 50 { print "⚠️ " f ": benchmark " $1 " warm fused RSD " $5 " is outside [0,50)"; bad=1; exit 1 }
        $7 < 0 || $7 >= 50 { print "⚠️ " f ": benchmark " $1 " cold baseline RSD " $7 " is outside [0,50)"; bad=1; exit 1 }
        $9 < 0 || $9 >= 50 { print "⚠️ " f ": benchmark " $1 " cold fused RSD " $9 " is outside [0,50)"; bad=1; exit 1 }
        $11 < 0 || $11 >= 50 { print "⚠️ " f ": benchmark " $1 " tuned baseline RSD " $11 " is outside [0,50)"; bad=1; exit 1 }
        $13 < 0 || $13 >= 50 { print "⚠️ " f ": benchmark " $1 " tuned fused RSD " $13 " is outside [0,50)"; bad=1; exit 1 }
        $4/$2 <= 0 || $4/$2 >= 5 { print "⚠️ " f ": benchmark " $1 " warm ratio " $4/$2 " is outside (0,5)"; bad=1; exit 1 }
        $8/$6 <= 0 || $8/$6 >= 5 { print "⚠️ " f ": benchmark " $1 " cold ratio " $8/$6 " is outside (0,5)"; bad=1; exit 1 }
        $12/$10 <= 0 || $12/$10 >= 5 { print "⚠️ " f ": benchmark " $1 " tuned ratio " $12/$10 " is outside (0,5)"; bad=1; exit 1 }
        $16 <= 0 || $17 <= 0 { print "⚠️ " f ": benchmark " $1 " has a non-positive cold interval [" $16 "," $17 "]"; bad=1; exit 1 }
        $18 <= 0 || $19 <= 0 { print "⚠️ " f ": benchmark " $1 " has a non-positive warm interval [" $18 "," $19 "]"; bad=1; exit 1 }
        $8/$6 < $16 * 0.999 || $8/$6 > $17 * 1.001 { print "⚠️ " f ": benchmark " $1 " cold ratio " $8/$6 " falls outside its own interval [" $16 "," $17 "]"; bad=1; exit 1 }
        $12/$10 < $18 * 0.999 || $12/$10 > $19 * 1.001 { print "⚠️ " f ": benchmark " $1 " tuned ratio " $12/$10 " falls outside its own interval [" $18 "," $19 "]"; bad=1; exit 1 }
        $26 < 0 { print "⚠️ " f ": benchmark " $1 " has a negative JMH error share " $26; bad=1; exit 1 }
        { n++; if ($12/$10 < 1) faster++ }
        END {
            if (bad) { exit 1 }
            if (n != 12) { print "⚠️ " f " holds " n " benchmarks, the paper claims twelve"; exit 1 }
            if (faster < 3) { print "⚠️ " f " shows " faster " pipelines faster after fusion, the paper claims several were"; exit 1 }
        }
    ' "${csv}"
    echo "👍🏻 sabj25-jvms timings are sane in ${csv}"
done

counts=(tables/sabj25-jvms/bases-ops/*.txt tables/sabj25-jvms/hones-ops/*.txt)
[ "${#counts[@]}" -gt 0 ] || fail "no sabj25-jvms operation counts found, the build never counted the stream operations of the benchmarks"
for txt in "${counts[@]}"; do
    awk -v f="${txt}" '
        NF != 2 { print "⚠️ " f " line " NR " has " NF " fields, expected a method and a count"; bad=1; exit 1 }
        $2 <= 0 { print "⚠️ " f ": method " $1 " constructs " $2 " stream operations"; bad=1; exit 1 }
        $1 == "stateless" { seen = 1 }
        END {
            if (bad) { exit 1 }
            if (!seen) { print "⚠️ " f " holds no count for stateless, which the results narrative quotes"; exit 1 }
        }
    ' "${txt}"
done
echo "👍🏻 sabj25-jvms counted the stream operations of every build"

oss=(tables/oss-repos/csvs/*.csv)
[ "${#oss[@]}" -gt 0 ] || fail "no oss-repos CSVs found, the build produced no repository data"
for csv in "${oss[@]}"; do
    awk -F',' -v f="${csv}" '
        NF != 17 { print "⚠️ " f " line " NR " has " NF " fields, expected 17"; bad=1; exit 1 }
        $2 <= 0 { print "⚠️ " f ": repository " $1 " has non-positive lines of code " $2; bad=1; exit 1 }
        $6 > 0 && $8 <= 0 { print "⚠️ " f ": repository " $1 " ran but has non-positive post-fusion time " $8; bad=1; exit 1 }
        $6 > 0 && $13 <= 0 { print "⚠️ " f ": repository " $1 " ran but was never timed compiling, so Hone has no share to report"; bad=1; exit 1 }
        $6 > 0 && ($8/$6 < 0.5 || $8/$6 > 1.5) { print "⚠️ " f ": repository " $1 " test-time ratio " $8/$6 " is outside [0.5,1.5], fusion should add no penalty"; bad=1; exit 1 }
    ' "${csv}"
    echo "👍🏻 oss-repos test times show no penalty in ${csv}"
done

trials=(tables/random-pipelines/runs/*.csv)
[ "${#trials[@]}" -gt 0 ] || fail "no random-pipelines rows found, the build ran no differential trial"
for csv in "${trials[@]}"; do
    awk -F',' -v f="${csv}" '
        NF != 11 { print "⚠️ " f " line " NR " has " NF " fields, expected 11"; bad=1; exit 1 }
        $2 <= 0 { print "⚠️ " f ": program " $1 " holds " $2 " pipelines"; bad=1; exit 1 }
        $4 <= 0 { print "⚠️ " f ": program " $1 " uses no stream operation, the generator is broken"; bad=1; exit 1 }
        $7 > $6 { print "⚠️ " f ": program " $1 " gained stream operations, " $6 " became " $7; bad=1; exit 1 }
        $8 != 0 { print "⚠️ " f ": program " $1 " changed " $8 " printed values, the rewrite is not behavior-preserving"; bad=1; exit 1 }
        $2 >= 10 && $9 >= $2 { print "⚠️ " f ": program " $1 " lost every rewritten class, so nothing was compared"; bad=1; exit 1 }
        { fused += $5; values += $3; pipelines += $2 }
        END {
            if (bad) { exit 1 }
            # A smoke build holds one or two pipelines, too few to be sure of
            # fusing anything, so the aggregate claims are checked only when
            # the program is large enough to make them:
            if (pipelines >= 10 && fused <= 0) { print "⚠️ " f " shows no fused pipeline, the experiment proves nothing"; exit 1 }
            if (pipelines >= 10 && values <= 0) { print "⚠️ " f " compared no printed value"; exit 1 }
        }
    ' "${csv}"
    echo "👍🏻 random-pipelines preserved every compared value in ${csv}"
done

controls=(tables/streamliner-vs-sabj25/strms/*.control)
[ "${#controls[@]}" -gt 0 ] || fail "no Streamliner control files found, the build produced no data"
for control in "${controls[@]}"; do
    awk -F',' -v f="${control}" '
        $NF != "ok" { print "⚠️ " f ": control benchmark " $1 " was not transformed (" $2 "), the Streamliner harness may be broken"; bad=1; exit 1 }
        { n++ }
        END { if (!bad && n != 9) { print "⚠️ " f " holds " n " control benchmarks, expected nine"; exit 1 } }
    ' "${control}"
    echo "👍🏻 Streamliner transformed all nine control benchmarks in ${control}"
done

methods=(tables/streamliner-vs-sabj25/strms/*.methods)
[ "${#methods[@]}" -gt 0 ] || fail "no Streamliner methods files found, the build produced no data"
for method in "${methods[@]}"; do
    awk -F',' -v f="${method}" '
        $NF == "ok" { print "⚠️ " f ": benchmark " $1 " was transformed, the paper claims all twelve are rejected"; bad=1; exit 1 }
        { n++ }
        END { if (!bad && n != 12) { print "⚠️ " f " holds " n " benchmarks, the paper claims twelve"; exit 1 } }
    ' "${method}"
    echo "👍🏻 Streamliner rejected all twelve sabj25 benchmarks in ${method}"
done
