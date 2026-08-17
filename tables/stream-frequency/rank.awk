# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Aggregate the per-library ".ops" files (each line: "name kind count") into a
# corpus-wide ranking of the most frequent intermediate stream operations,
# printed as LaTeX rows. Only the head of the ranking is listed, the tail is
# folded into one "Others" row. COMPACT trims the share to one decimal.

{ c[$1] += $3; kind[$1] = $2; total += $3 }

END {
    d = ENVIRON["COMPACT"] ? 1 : 2;
    m = 0;
    for (o in c) { name[m] = o; m++ }
    for (i = 0; i < m; i++)
        for (j = i + 1; j < m; j++)
            if (c[name[j]] > c[name[i]]) { t = name[i]; name[i] = name[j]; name[j] = t }
    label["prior"] = "map/filter"; label["stateless"] = "stateless";
    label["stateful"] = "stateful"; label["sinkbound"] = "sink-bound";
    top = (m < 7 ? m : 7);
    for (i = 0; i < top; i++) {
        o = name[i];
        printf "  \\texttt{%s()} & %s & %d & %.*f\\%%\\\\\n", \
            o, label[kind[o]], c[o], d, (total ? c[o] / total * 100 : 0);
        listed += c[o];
    }
    if (m > top) {
        printf "  \\multicolumn{2}{r}{Other %d operations:} & %d & %.*f\\%%\\\\\n", \
            m - top, total - listed, d, \
            (total ? (total - listed) / total * 100 : 0);
    }
}
