#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

# The figures tex/results.tex quotes from the coverage matrix. Each one is a
# clause rather than a bare number, so that the prose cannot answer RQ1 more
# cleanly than the matrix does: if a cell stops fusing, the sentence in the
# paper changes with it.
#
# The residue is grouped rather than enumerated. Listing fifty cells says
# nothing a reader can hold, while the grouping says where the rule set stops:
# on which stream shapes an operation fuses, beside which neighbours, and with
# which kind of argument.

# shellcheck disable=SC1091
source ../functions.sh

quote() {
    ${PRINTF} '%s\\endinput' "$2" > "$1.tex"
    echo "Quote $1: $2"
}

rows=$(cat runs/*.csv | sort)

tally() {
    echo "${rows}" | awk -F, -v want="$1" '
        $8 ~ want { n++ } END { printf "%d", n + 0 }'
}

# A run of operation names, as an English list of \ff{} spans. Each separator
# carries an \allowbreak, since a run of typewriter spans has nowhere else to
# break and would otherwise push the line into the margin.
listed() {
    ${PRINTF} '%s\n' "$@" | awk '
        $0 != "" { c[n++] = "\\ff{" $0 "()}" }
        END {
            for (i = 0; i < n; i++) {
                if (i) {
                    printf (i == n - 1 ? (n > 2 ? ", and " : " and ") : ", ")
                    printf "\\allowbreak{}"
                }
                printf "%s", c[i]
            }
        }'
}

# How a shape and an argument are said in prose, for the sentences that have
# to name a cell rather than count it:
english() {
    case "$1" in
        Stream) ${PRINTF} 'an object stream' ;;
        Int) ${PRINTF} 'an \\ff{IntStream}' ;;
        Long) ${PRINTF} 'a \\ff{LongStream}' ;;
        Double) ${PRINTF} 'a \\ff{DoubleStream}' ;;
        *) ${PRINTF} 'a stream' ;;
    esac
}

argued() {
    case "$1" in
        capturing) ${PRINTF} ' with a capturing lambda' ;;
        methodref) ${PRINTF} ' with a method reference' ;;
        object) ${PRINTF} ' with a functional object' ;;
        *) ${PRINTF} '' ;;
    esac
}

cells=$(echo "${rows}" | ${GREP} -c .)
quote cells "${cells}"
quote fused "$(tally '^fused$')"
quote intact "$(tally '^intact$')"
quote rejected "$(numeral "$(tally '^rejected$')")"

# How many operations fuse in at least one probe, and which fuse in none. The
# abstract, the introduction, and the conclusion quote it in place of a claim
# that every sink-free operation fuses, which the matrix does not support:
mapfile -t operations < <(echo "${rows}" | awk -F, '{ print $2 }' | sort -u)
mapfile -t unreached < <(echo "${rows}" | awk -F, '
    { seen[$2] = 1 }
    $8 == "fused" { won[$2] = 1 }
    END { for (op in seen) { if (!won[op]) { print op } } }' | sort)
if [ "${#unreached[@]}" -eq 0 ]; then
    quote reach "all ${#operations[@]} sink-free operations fuse in at least one probe"
else
    quote reach "$((${#operations[@]} - ${#unreached[@]})) of the ${#operations[@]} sink-free operations fuse in at least one probe, while $(listed "${unreached[@]}") fuse in none"
fi

# Where each operation fuses across the stream shapes, reading only the cells
# that carry a plain argument and a neighbour of another kind. An operation
# lands in exactly one group, and one that lands in none is named anyway,
# rather than dropped, so a change in the data cannot quietly shrink the prose.
group() {
    echo "${rows}" | awk -F, -v want="$1" '
        $5 == "mixed" && ($4 == "lambda" || $4 == "none") {
            seen[$2] = 1
            total[$2] += 1
            if ($8 == "fused") { won[$2] += 1 }
            if ($3 == "Stream") { object[$2] = ($8 == "fused") }
            else {
                primitives[$2] += 1
                if ($8 == "fused") { primitive[$2] += 1 }
            }
        }
        END {
            for (op in seen) {
                if (won[op] == total[op]) { kind = "everywhere" }
                else if (won[op] == 0) { kind = "never" }
                else if (object[op] && primitives[op] > 0 && primitive[op] == 0) {
                    kind = "object"
                } else { kind = "other" }
                if (kind == want) { print op }
            }
        }' | sort
}

mapfile -t everywhere < <(group everywhere)
mapfile -t objectonly < <(group object)
mapfile -t never < <(group never)
mapfile -t other < <(group other)

quote everywhere "$(listed "${everywhere[@]}")"
quote objectonly "$(listed "${objectonly[@]}")"
if [ "${#never[@]}" -eq 0 ]; then
    quote nevermixed 'Every operation fuses beside an operation of another kind.'
else
    count=$(numeral "${#never[@]}")
    quote nevermixed "${count^} do not fuse beside another kind at all: $(listed "${never[@]}")."
fi
if [ "${#other[@]}" -eq 0 ]; then
    quote elsewhere ''
else
    quote elsewhere " $(listed "${other[@]}") $([ "${#other[@]}" -eq 1 ] && echo 'fuses' || echo 'fuse') on some shapes and not others."
fi

# Which operations accept each way of writing the argument, on the shape the
# argument dimension was read on:
accepts() {
    echo "${rows}" | awk -F, -v a="$1" '
        $4 == a && $5 == "mixed" && $8 == "fused" { print $2 }' | sort
}

for kind in capturing methodref object; do
    mapfile -t taking < <(accepts "${kind}")
    quote "arg-${kind}" "$(listed "${taking[@]}")"
done

# The operations that fuse beside a copy of themselves and nowhere else: what
# the "Alike" column of the table carries, said in words.
unmixed=()
while IFS=, read -r _ operation shape argument neighbour _ _ verdict; do
    [ "${neighbour}" = 'alike' ] || continue
    [ "${verdict}" = 'fused' ] || continue
    echo "${rows}" | awk -F, -v o="${operation}" -v s="${shape}" \
        -v a="${argument}" '
        $2 == o && $3 == s && $4 == a && $5 == "mixed" && $8 == "intact" {
            found = 1
        }
        END { exit !found }' || continue
    unmixed+=("${operation}")
done < <(echo "${rows}")
quote unmixed "$(listed "${unmixed[@]}")"

# The probes the rewriter would not process, named in a sentence of their own,
# since which shape defeats the implementation is the useful part and a count
# alone would hide it:
refusals=()
while IFS=, read -r _ operation shape argument _ _ _ verdict; do
    [ "${verdict}" = 'rejected' ] || continue
    refusals+=("\\ff{${operation}()} on $(english "${shape}")$(argued "${argument}")")
done < <(echo "${rows}")
if [ "${#refusals[@]}" -eq 0 ]; then
    quote refusal 'The rewriter processed every probe.'
else
    quote refusal "The rewriter refused to process $(${PRINTF} '%s\n' "${refusals[@]}" | awk '
        { c[n++] = $0 }
        END {
            for (i = 0; i < n; i++) {
                if (i) { printf (i == n - 1 ? (n > 2 ? ", and " : " and ") : ", ") }
                printf "%s", c[i]
            }
        }') at all, which we report as a defect of the implementation rather than of the calculus, since the same operation fuses when its argument is written as a lambda."
fi

# The answer to RQ1, as one clause, built from the matrix rather than asserted
# beside it. A probe the rewriter refused is named separately from one whose
# value moved, since the first says the rewrite never happened and the second
# says it happened and was wrong.
changed=$(tally '^changed$')
broken=$(tally '^broken')
refused=$(tally '^rejected$')
answer="$(tally '^fused$') of the ${cells} cells fuse"
if [ "$((changed + broken))" -gt 0 ]; then
    answer="${answer}, and $(numeral "$((changed + broken))") of them no longer print what they printed before"
else
    answer="${answer}, and every cell the rewriter accepted still prints what it printed before"
fi
if [ "${refused}" -gt 0 ]; then
    answer="${answer}, while $(numeral "${refused}") it refused to rewrite at all"
fi
quote verdict "${answer}"
