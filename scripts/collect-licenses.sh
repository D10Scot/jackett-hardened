#!/usr/bin/env bash
# Collect the licence notice of every restored NuGet package into <out> (STANDARD 9.1). Gate: every package must end up with a
# licence text, either shipped in the package or rendered from its nuspec (SPDX expression, or a licenseUrl on the known-URL list
# below) plus the nuspec copyright line. A package with neither fails the build unless listed in the exceptions file.
#   usage: collect-licenses.sh <nuget-cache> <spdx-dir> <exceptions-file> <out>
set -euo pipefail
cache=${1:?nuget cache dir}; spdx=${2:?spdx text dir}; exc=${3:?exceptions file}; out=${4:?out dir}
# licenseUrl values that unambiguously name a licence (nuspec has no <license> element). URL -> SPDX id.
url_to_spdx() {
  case "$1" in
    https://raw.githubusercontent.com/aspnet/AspNetCore/2.0.0/LICENSE.txt) echo Apache-2.0 ;;
    *) echo "" ;;
  esac
}
# exact, case-insensitive match on the first field (a package id contains '.', which is a wildcard to a regex).
listed() { awk -v id="$1" 'tolower($1) == tolower(id) { f = 1 } END { exit !f }' "${exc}"; }
supplied="$(dirname "${exc}")/nuget-supplied"
fail=0; n=0; rendered=0; excepted=0; supplied_n=0
shopt -s nullglob nocaseglob
for pdir in "${cache}"/*/*/; do
  pdir=${pdir%/}; ver=${pdir##*/}; id=${pdir%/*}; id=${id##*/}
  n=$((n+1)); dest="${out}/${id}/${ver}"; mkdir -p "${dest}"
  nuspec="${pdir}/${id}.nuspec"
  [ -f "${nuspec}" ] || { echo "collect-licenses: ${id} ${ver}: no nuspec" >&2; fail=1; continue; }
  install -m 0444 "${nuspec}" "${dest}/${id}.nuspec"
  have=0
  for f in "${pdir}"/LICENSE* "${pdir}"/LICENCE* "${pdir}"/COPYING*; do
    [ -s "${f}" ] && { install -m 0444 "${f}" "${dest}/${f##*/}"; have=1; }
  done
  # NOTICE files are shipped as well, but a NOTICE is not a licence text: it never satisfies the gate on its own.
  for f in "${pdir}"/NOTICE*; do
    [ -f "${f}" ] && install -m 0444 "${f}" "${dest}/${f##*/}"
  done
  if [ "${have}" = 0 ]; then
    expr=$(sed -n 's/.*<license type="expression">\([^<]*\)<\/license>.*/\1/p' "${nuspec}" | head -1)
    url=$(sed -n 's/.*<licenseUrl>\([^<]*\)<\/licenseUrl>.*/\1/p' "${nuspec}" | head -1)
    [ -n "${expr}" ] || expr=$(url_to_spdx "${url}")
    copyright=$(sed -n 's/.*<copyright>\([^<]*\)<\/copyright>.*/\1/p' "${nuspec}" | head -1)
    if [ -n "${expr}" ] && [ -f "${spdx}/${expr}.txt" ]; then
      {
        echo "Package: ${id} ${ver}"
        echo "SPDX-License-Identifier: ${expr}"
        echo "Copyright (from the package nuspec): ${copyright:-none declared by the package}"
        echo
        grep -v -e '<year>' "${spdx}/${expr}.txt"
      } > "${dest}/LICENSE-${expr}.txt"
      chmod 0444 "${dest}/LICENSE-${expr}.txt"; rendered=$((rendered+1)); have=1
    fi
  fi
  # A licence text committed in licenses/nuget-supplied/<id>.<version>.LICENSE (verbatim upstream text or the upstream licence grant, with
  # provenance). It is tied to the version it was checked against: a bumped package needs a newly checked text.
  if [ "${have}" = 0 ] && [ -s "${supplied}/${id}.${ver}.LICENSE" ]; then
    install -m 0444 "${supplied}/${id}.${ver}.LICENSE" "${dest}/LICENSE-supplied.txt"; have=1; supplied_n=$((supplied_n+1))
  fi
  if [ "${have}" = 0 ]; then
    if listed "${id}"; then excepted=$((excepted+1)); echo "collect-licenses: ${id} ${ver}: no licence text (listed exception)" >&2
    else echo "collect-licenses: ${id} ${ver}: NO LICENCE TEXT (no file, no SPDX text for expression '${expr:-none}') and not an exception" >&2; fail=1; fi
  elif listed "${id}"; then
    echo "collect-licenses: ${id} ${ver}: stale exception (licence text now present)" >&2; fail=1
  fi
done
[ "${n}" -gt 0 ] || { echo "collect-licenses: no packages found in ${cache}" >&2; exit 1; }
echo "collect-licenses: ${n} packages, ${rendered} rendered from SPDX, ${supplied_n} supplied, ${excepted} excepted"
exit "${fail}"
