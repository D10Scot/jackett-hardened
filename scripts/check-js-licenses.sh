#!/usr/bin/env bash
# Gate (STANDARD 9.1, vendored browser libraries): every row of docs/third-party-js.md names a shipped notice file under licenses/js/
# that exists and contains the operative text of the licence the row declares (MIT permission grant, BSD-3 binary-redistribution
# clause plus disclaimer, Apache-2.0 text). Every file in licenses/js/ must be referenced by a row.
#   usage: check-js-licenses.sh <third-party-js.md> <licenses/js dir>
set -euo pipefail
md=${1:?table file}; dir=${2:?notice dir}
fail=0; rows=0; seen=$(mktemp); trap 'rm -f "${seen}"' EXIT
while IFS='|' read -r _ lib ver lic file _; do
  file=$(echo "${file}" | tr -d '` '); lic=$(echo "${lic}" | tr -d ' ')
  [ -n "${file}" ] || continue
  rows=$((rows+1)); echo "${file}" >> "${seen}"
  [ -s "${dir}/${file}" ] || { echo "check-js-licenses:${lib}: notice file ${file} missing or empty" >&2; fail=1; continue; }
  case "${lic}" in
    MIT) pat='Permission is hereby granted, free of charge' ;;
    BSD-3-Clause) pat='Redistributions in binary form must reproduce' ;;
    Apache-2.0) pat='Apache License' ;;
    *) echo "check-js-licenses:${lib}: unknown licence id '${lic}'" >&2; fail=1; continue ;;
  esac
  grep -q -- "${pat}" "${dir}/${file}" || { echo "check-js-licenses:${lib}: ${file} does not contain the ${lic} text ('${pat}')" >&2; fail=1; }
  [ "${lic}" != "BSD-3-Clause" ] || grep -q 'THIS SOFTWARE IS PROVIDED' "${dir}/${file}" || { echo "check-js-licenses:${lib}: ${file} lacks the BSD disclaimer" >&2; fail=1; }
done < <(grep -E '^\| .*\| `' "${md}")
[ "${rows}" -gt 0 ] || { echo "check-js-licenses: no table rows found in ${md}" >&2; exit 1; }
for f in "${dir}"/*; do
  grep -qx "${f##*/}" "${seen}" || { echo "check-js-licenses: ${f##*/} is not referenced by any row of ${md}" >&2; fail=1; }
done
echo "check-js-licenses: ${rows} libraries"
exit "${fail}"
