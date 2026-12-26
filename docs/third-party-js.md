# Vendored browser libraries in Jackett's web UI

Jackett commits these libraries as static files under `src/Jackett.Common/Content/libs/` and `bootstrap/` (no
`package.json`), so no scanner or SBOM sees them. It also ships fonts, style sheets and images from other projects. This list is hand-maintained from the file headers at the pinned upstream version. The licence text of each library is shipped
alongside it (table below).

| Library | Version (from file header) | Licence | Notice file (shipped under `/usr/share/doc/jackett/third-party-js/`) | Shipped files (under `Content/`) |
| --- | --- | --- | --- | --- |
| jQuery | 3.6.0 | MIT | `jquery-3.6.0.LICENSE.txt` | `libs/jquery.min.js` |
| Bootstrap (css, js) | 3.3.4 | MIT | `bootstrap-3.3.4.LICENSE` | `bootstrap/bootstrap.min.css bootstrap/bootstrap.min.js` |
| Handlebars | 3.0.3 | MIT | `handlebars-3.0.3.LICENSE` | `libs/handlebars.min.js` |
| Moment.js | 2.10.6 | MIT | `moment-2.10.6.LICENSE` | `libs/moment.min.js` |
| DataTables | 1.10.13 | MIT | `datatables-1.10.13.LICENSE` | `libs/jquery.dataTables.min.js css/jquery.dataTables.min.css images/sort_asc.png images/sort_asc_disabled.png images/sort_both.png images/sort_desc.png images/sort_desc_disabled.png` |
| filesize.js | 3.1.2 | BSD-3-Clause | `filesize-3.1.2.LICENSE` | `libs/filesize.min.js` |
| Tagify | no version in header | MIT | `tagify.LICENSE` | `libs/tagify.min.js libs/jQuery.tagify.min.js css/tagify.css` |
| bootstrap-multiselect | no version in header | Apache-2.0 | `bootstrap-multiselect.LICENSE` | `libs/bootstrap-multiselect.js css/bootstrap-multiselect.css` |
| bootstrap-notify | 3.0.2 | MIT | `bootstrap-notify-3.0.2.LICENSE` | `libs/bootstrap-notify.js` |
| normalize.css (inside bootstrap.min.css) | 3.0.2 | MIT | `normalize.css-3.0.2.LICENSE` | `bootstrap/bootstrap.min.css` |
| Glyphicons Halflings (with Bootstrap) | 1.009 (font metadata) | MIT | `glyphicons-halflings.LICENSE` | `fonts/glyphicons-halflings-regular.eot fonts/glyphicons-halflings-regular.svg fonts/glyphicons-halflings-regular.ttf fonts/glyphicons-halflings-regular.woff fonts/glyphicons-halflings-regular.woff2` |
| Font Awesome CSS | 4.3.0 | MIT | `font-awesome-4.3.0.css.LICENSE` | `css/font-awesome.min.css` |
| Font Awesome fonts | 4.3.0 | OFL-1.1 | `font-awesome-4.3.0.font.LICENSE` | `fonts/fontawesome-webfont.eot fonts/fontawesome-webfont.svg fonts/fontawesome-webfont.ttf fonts/fontawesome-webfont.woff fonts/fontawesome-webfont.woff2 fonts/FontAwesome.otf` |
| animate.css | no version in header | MIT | `animate.css.LICENSE` | `animate.css` |

Provenance of the notice texts (fetched 2026-11-30 from raw.githubusercontent.com, committed verbatim):

- jQuery, Bootstrap, Handlebars, Moment, DataTables, filesize.js and bootstrap-notify: the `LICENSE` file at the upstream tag matching the version in the vendored file header. filesize.js 3.1.2 is BSD-3-Clause ("Copyright (c) 2015, Jason Mulligan"), and its vendored header names no licence, so the upstream tag is the only source.
- bootstrap-multiselect: the vendored file's own header (Apache-2.0 or BSD-3-Clause, copyright 2012-2018 David Stutz) followed by the full SPDX Apache-2.0 text.
- Tagify: the vendored file has no version, header or copyright. The text is upstream `master` (MIT plus a no-rebranding clause), so it may differ from the vendored version. This is recorded as UD-008.

- Added 2026-12-22: normalize.css is the `LICENSE.md` at tag 3.0.2, verbatim. Font Awesome 4.3.0 publishes no licence file at its tag, so its notices pair the upstream licence statement with the SPDX text and the copyright holder named in the font metadata. The vendored animate.css matches none of the upstream tags compared (3.3.0 to 3.5.1), so its version is unidentified: its own header is the licence statement, paired with the SPDX MIT text. The Glyphicons notice carries the copyright line from the font metadata, Bootstrap's statement about the fonts and Bootstrap's licence; that MIT covers the fonts is an inference, as the statement names no licence.

`scripts/check-js-licenses.sh` runs in the build stage against the published `Content/` directory. It fails the build when a shipped file has neither a row here nor a line in `licenses/web-assets-own.txt`, when a listed file is not shipped, when a row lacks its notice file, when a notice does not contain the declared licence's text, or when a notice file has no row. It works on file names: a library replaced under the same name, or embedded inside another file (as normalize.css is), is not detected.

Known vulnerable versions among them are recorded in the image repository's `docs/known-defects.md`.
