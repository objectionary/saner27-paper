#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# This script verifies that the claims the paper makes about the repository
# table hold for the freshly collected data; every check mirrors one sentence
# of the prose, and a failing check means the data contradicts that sentence,
# so the sentence must be revised. The benchmark table has a counterpart in
# tables/sabj25-jvms, which this one follows; what makes it necessary here is
# that the answer to RQ2 is a written-out "yes" in four places, while the
# clause make-quotes.sh renders beside it adapts to whatever the runs did, so
# a regression would leave the two contradicting each other in one paper.

# shellcheck disable=SC1091
source ../functions.sh

fail() {
    echo "⚠️ $1"
    exit 1
}

# Three of the counts that every reduced row carries, as make-csv.sh writes
# them: how many runs were attempted, meaning their suite was green before
# fusion and the rewrite therefore had something to break, how many of those
# were still green after it, and in how many modules the rewrite refused to run.
read -r attempted passed hfails < <(${FIND} csvs -name '*.csv' -exec cat {} + \
    | awk -F, '{ a += $14; p += $15; h += $16 } END { printf "%d %d %d\n", a, p, h }')

# Without one green suite to start from there is nothing the rewrite could
# have broken, so a paper that answers RQ2 at all answers it from nothing:
if [ "${attempted}" -eq 0 ]; then
    fail "no repository had a suite that passed before fusion, so the text cannot say what fusion did to it"
fi

# The abstract says every test suite kept passing, the introduction says it
# keeps passing, the summary of the results answers RQ2 "yes for
# correctness", and the conclusion finds no correctness regression in what
# the suites reach; all four are written out rather than rendered, so only a
# check keeps them from outliving the run that earned them:
if [ "${passed}" -ne "${attempted}" ]; then
    fail "$(( attempted - passed )) of ${attempted} suite $(noun "${attempted}" run runs) green before fusion failed after it, while the text answers RQ2 yes for correctness"
fi

echo "👍🏻 the repository table supports every claim of the results narrative, over ${attempted} suite $(noun "${attempted}" run runs) and ${hfails} refused $(noun "${hfails}" module modules)"
