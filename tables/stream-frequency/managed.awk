# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

# Print "groupId:artifactId:version" for every dependency a Maven BOM manages,
# resolving property placeholders against the <properties> of the same file.
# Blocks inside <exclusions> hold coordinates too, and they name what to leave
# out rather than what to depend on, so they are skipped. Entries published as
# a pom, and the BOMs and parents among them, hold no classes to scan.

function val(s) { sub(/^[^>]*>/, "", s); sub(/<.*/, "", s); return s }

/<properties>/ { props = 1; next }
/<\/properties>/ { props = 0; next }

props && /^[ \t]*<[a-zA-Z0-9._-]+>[^<]+<\// {
    key = $0
    sub(/^[ \t]*</, "", key)
    sub(/>.*/, "", key)
    p[key] = val($0)
    next
}

/<dependencyManagement>/ { dm = 1 }
/<\/dependencyManagement>/ { dm = 0 }
!dm { next }

/<exclusions>/ { ex = 1 }
/<\/exclusions>/ { ex = 0; next }
ex { next }

/<dependency>/ { g = ""; a = ""; v = ""; t = ""; next }
/<groupId>/ { if (g == "") g = val($0); next }
/<artifactId>/ { if (a == "") a = val($0); next }
/<version>/ { if (v == "") v = val($0); next }
/<type>/ { t = val($0); next }

/<\/dependency>/ {
    if (g == "" || a == "" || v == "" || t == "pom") { next }
    if (v ~ /^\$\{/) {
        key = v
        gsub(/[${}]/, "", key)
        if (!(key in p)) { next }
        v = p[key]
    }
    if (v ~ /[${}]/ || a ~ /-(bom|parent)$/) { next }
    print g ":" a ":" v
}
