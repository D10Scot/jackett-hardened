# Vendored browser libraries in Jackett's web UI

Jackett commits these libraries as static files under `src/Jackett.Common/Content/libs/` and `bootstrap/` (no
`package.json`), so no scanner or SBOM sees them. This list is hand-maintained from the file headers at the pinned upstream version. The licence text of each library is shipped
alongside it (table below).

| Library | Version (from file header) | Licence | Notice file (shipped under `/usr/share/doc/jackett/third-party-js/`) |
| --- | --- | --- | --- |
| jQuery | 3.6.0 | MIT | `jquery-3.6.0.LICENSE.txt` |
| Bootstrap (css, js) | 3.3.4 | MIT | `bootstrap-3.3.4.LICENSE` |
| Handlebars | 3.0.3 | MIT | `handlebars-3.0.3.LICENSE` |
| Moment.js | 2.10.6 | MIT | `moment-2.10.6.LICENSE` |
| DataTables | 1.10.13 | MIT | `datatables-1.10.13.LICENSE` |
| filesize.js | 3.1.2 | BSD-3-Clause | `filesize-3.1.2.LICENSE` |
| Tagify | no version in header | MIT | `tagify.LICENSE` |
| bootstrap-multiselect | no version in header | Apache-2.0 | `bootstrap-multiselect.LICENSE` |
| bootstrap-notify | 3.0.2 | MIT | `bootstrap-notify-3.0.2.LICENSE` |

Provenance of the notice texts (fetched 2026-11-30 from raw.githubusercontent.com, committed verbatim):

- jQuery, Bootstrap, Handlebars, Moment, DataTables, filesize.js and bootstrap-notify: the `LICENSE` file at the upstream tag matching the version in the vendored file header. filesize.js 3.1.2 is BSD-3-Clause ("Copyright (c) 2015, Jason Mulligan"), and its vendored header names no licence, so the upstream tag is the only source.
- bootstrap-multiselect: the vendored file's own header (Apache-2.0 or BSD-3-Clause, copyright 2012-2018 David Stutz) followed by the full SPDX Apache-2.0 text.
- Tagify: the vendored file has no version, header or copyright. The text is upstream `master` (MIT plus a no-rebranding clause), so it may differ from the vendored version. This is recorded as UD-008.

`scripts/check-js-licenses.sh` runs in the build stage and fails the build when a row lacks its notice file, when a file does not contain the declared licence's text, or when a notice file has no row.

Known vulnerable versions among them are recorded in the image repository's `docs/known-defects.md`.
