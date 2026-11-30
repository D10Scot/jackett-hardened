# Vendored browser libraries in Jackett's web UI

Jackett commits these libraries as static files under `src/Jackett.Common/Content/libs/` and `bootstrap/` (no
`package.json`), so no scanner or SBOM sees them. Each file keeps its upstream licence header inside the file; this list
is hand-maintained from those headers at the pinned upstream version and is shipped as the notice for them.

| Library | Version (from file header) | Licence |
| --- | --- | --- |
| jQuery | 3.6.0 | MIT |
| Bootstrap (css, js) | 3.3.4 | MIT |
| Handlebars | 3.0.3 | MIT (copyright 2011-2014 Yehuda Katz) |
| Moment.js | 2.10.6 | MIT |
| DataTables | 1.10.13 | MIT (header points to datatables.net/license) |
| filesize.js | 3.1.2 | not stated in the file header (copyright 2015 Jason Mulligan); upstream project licence not verified here |
| Tagify | no version in header | MIT (string present in the file, no copyright header) |
| bootstrap-multiselect | no version in header | Apache-2.0 (header, copyright 2012-2018 David Stutz) |
| bootstrap-notify | 3.0.2 | MIT |

Known vulnerable versions among them are recorded in the image repository's `docs/known-defects.md`.
