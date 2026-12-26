#!/usr/bin/env bash
# Gate (STANDARD 9.1, vendored browser libraries): every row of docs/third-party-js.md names a shipped notice file under licenses/js/
# that exists and contains the operative text of the licence the row declares (MIT permission grant, BSD-3 binary-redistribution
# clause plus disclaimer, Apache-2.0 text, OFL-1.1 text). Every file in licenses/js/ must be referenced by a row. Every file in the
# published Content/ directory must be named in a row's last column or in the own-assets list, and every name listed must exist.
#   usage: check-js-licenses.sh <third-party-js.md> <licenses/js dir> <published Content dir> <own-assets list>
set -euo pipefail
md=${1:?table file}; dir=${2:?notice dir}; content=${3:?published Content dir}; own=${4:?own-assets list}
fail=0; rows=0; seen=$(mktemp); listed=$(mktemp); trap 'rm -f "${seen}" "${listed}"' EXIT
while IFS='|' read -r _ lib _ lic file files _; do
  file=$(echo "${file}" | tr -d '` '); lic=$(echo "${lic}" | tr -d ' ')
  [ -n "${file}" ] || continue
  rows=$((rows+1)); echo "${file}" >> "${seen}"
  files=$(echo "${files}" | tr -d '`')
  [ -n "${files// /}" ] || { echo "check-js-licenses:${lib}: row names no shipped file" >&2; fail=1; }
  for a in ${files}; do echo "${a}" >> "${listed}"; done
  [ -s "${dir}/${file}" ] || { echo "check-js-licenses:${lib}: notice file ${file} missing or empty" >&2; fail=1; continue; }
  case "${lic}" in
    MIT) pat='Permission is hereby granted, free of charge' ;;
    BSD-3-Clause) pat='Redistributions in binary form must reproduce' ;;
    Apache-2.0) pat='Apache License' ;;
    OFL-1.1) pat='SIL OPEN FONT LICENSE' ;;
    *) echo "check-js-licenses:${lib}: unknown licence id '${lic}'" >&2; fail=1; continue ;;
  esac
  grep -q -- "${pat}" "${dir}/${file}" || { echo "check-js-licenses:${lib}: ${file} does not contain the ${lic} text ('${pat}')" >&2; fail=1; }
  [ "${lic}" != "BSD-3-Clause" ] || grep -q 'THIS SOFTWARE IS PROVIDED' "${dir}/${file}" || { echo "check-js-licenses:${lib}: ${file} lacks the BSD disclaimer" >&2; fail=1; }
done < <(grep -E '^\| .*\| `' "${md}")
[ "${rows}" -gt 0 ] || { echo "check-js-licenses: no table rows found in ${md}" >&2; exit 1; }
for f in "${dir}"/*; do
  grep -qx "${f##*/}" "${seen}" || { echo "check-js-licenses: ${f##*/} is not referenced by any row of ${md}" >&2; fail=1; }
done
[ -d "${content}" ] || { echo "check-js-licenses: ${content} is not a directory" >&2; exit 1; }
[ -s "${own}" ] || { echo "check-js-licenses: ${own} missing or empty" >&2; exit 1; }
while read -r a reason; do
  case "${a}" in ''|'#'*) continue ;; esac
  [ -n "${reason}" ] || { echo "check-js-licenses: ${a} in ${own} has no reason" >&2; fail=1; }
  ! grep -qxF -- "${a}" "${listed}" || { echo "check-js-licenses: ${a} is both in a table row and in ${own}" >&2; fail=1; }
  echo "${a}" >> "${listed}"
done < "${own}"
shipped=0
while IFS= read -r p; do
  p=${p#"${content}"/}; shipped=$((shipped+1))
  grep -qxF -- "${p}" "${listed}" || { echo "check-js-licenses: shipped asset Content/${p} has no row in ${md} and no line in ${own}" >&2; fail=1; }
done < <(find "${content}" -type f)
[ "${shipped}" -gt 0 ] || { echo "check-js-licenses: no files under ${content}" >&2; exit 1; }
while IFS= read -r a; do
  [ -f "${content}/${a}" ] || { echo "check-js-licenses: ${a} is listed but not shipped" >&2; fail=1; }
done < "${listed}"
echo "check-js-licenses: ${rows} rows, ${shipped} shipped files"
exit "${fail}"
