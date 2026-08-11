#!/usr/bin/env bash
# SPDX-FileCopyrightText: Copyright (c) 2025 Objectionary.com
# SPDX-License-Identifier: MIT

set -e -o pipefail

csv=$1

GREP=${GREP:-grep}
SED=${SED:-sed}
FIND=${FIND:-find}
AWK=$(command -v gawk || echo awk)

n=$(basename "${csv}")
n=${n%.*}
slug=$(echo "${n}" | cut -f2 -d'+')

coord=""
while read -r c _; do
    [ -z "${c}" ] && continue
    if [ "$(echo "${c}" | ${SED} 's/[.:]/_/g')" = "${slug}" ]; then
        coord="${c}"
        break
    fi
done < corpus.txt
test -n "${coord}" || { echo "No coordinate for slug ${slug} in corpus.txt"; exit 1; }

group=$(echo "${coord}" | cut -f1 -d:)
artifact=$(echo "${coord}" | cut -f2 -d:)
version=$(echo "${coord}" | cut -f3 -d:)
path=$(echo "${group}" | ${SED} 's:\.:/:g')
url="https://repo1.maven.org/maven2/${path}/${artifact}/${version}/${artifact}-${version}.jar"

if [ -e "${HOME}/.sdkman/bin/sdkman-init.sh" ] \
    && [ "$(basename "$(readlink "${HOME}/.sdkman/candidates/java/current" || true)")" != "${JVM}" ]; then
    # shellcheck disable=SC1091
    source ../sdk-use.sh "${JVM}" >&2 || echo "failed to switch JVM, using ${JVM} on PATH" >&2
fi

mkdir -p "$(dirname "${csv}")"
work="work/${slug}"
rm -rf "${work}"
mkdir -p "${work}"
jar="${work}/lib.jar"
ops="${csv%.csv}.ops"
: > "${ops}"

if ! curl -fsSL "${url}" -o "${jar}"; then
    echo "failed to download ${coord} from ${url}"
    printf '%s,%s,0,0,0,0,0,0,0,0\n' "${artifact}" "${version}" > "${csv}"
    rm -rf "${work}"
    exit 0
fi
echo "downloaded ${coord} ($(du -h "${jar}" | cut -f1))"

unzip -o -q "${jar}" -d "${work}/ex" || true

${FIND} "${work}/ex" -type f -name '*.class' \
    -not -path '*/META-INF/*' -not -name 'module-info.class' -print0 > "${work}/all.0"
total=$(tr -cd '\0' < "${work}/all.0" | wc -c | tr -d ' ')
echo "${coord}: ${total} classes"

streams=0
intops=0; sinkfree=0; beyond=0; chains=0; prior=0; ext=0
if [ "${total}" -gt 0 ]; then
    xargs -0 "${GREP}" -lE 'java/util/stream/(Int|Long|Double)?Stream' < "${work}/all.0" \
        2>/dev/null | tr '\n' '\0' > "${work}/streamed.0" || true
    streams=$(tr -cd '\0' < "${work}/streamed.0" | wc -c | tr -d ' ')
fi
echo "${coord}: ${streams} classes reference java.util.stream"

if [ "${streams}" -gt 0 ]; then
    xargs -0 javap -p -c < "${work}/streamed.0" 2>/dev/null \
        | "${AWK}" -f analyze.awk > "${work}/lines.txt" || true
    ${GREP} '^OP ' "${work}/lines.txt" | ${SED} 's/^OP //' > "${ops}" || true
    summary=$(${GREP} '^SUMMARY ' "${work}/lines.txt" | ${SED} 's/^SUMMARY //' || true)
    eval "$(echo "${summary}" | tr ' ' '\n')"
fi

printf '%s,%s,%d,%d,%d,%d,%d,%d,%d,%d\n' \
    "${artifact}" "${version}" "${total}" "${streams}" \
    "${intops}" "${sinkfree}" "${beyond}" "${chains}" "${prior}" "${ext}" > "${csv}"
echo "${coord}: ${chains} fusible chains, ${ext} extension-only, ${beyond} beyond-map/filter ops"
rm -rf "${work}"
