# Known defects

## Upstream defects carried

| ID | Defect | Evidence (file:line or run URL) | Impact | Status | Since |
| --- | --- | --- | --- | --- | --- |
| UD-001 | Jackett has no admin password by default (`AdminPassword` unset in ServerConfig); anyone who can reach 9117 gets the UI and API-key management. | `_notes/jackett-research.md` (runtime section); ServerConfig.cs | Unauthenticated LAN exposure if the port is published. | open, mitigate: set an admin password at first start and publish 9117 only on a trusted network | 2026-11-30 |
| UD-002 | Upstream signs nothing: lightweight tags, unsigned release commits, no checksum file, no GitHub attestations, built on Azure Pipelines. | `gh api repos/Jackett/Jackett/attestations/sha256:c9a121b0...` returned 404 (2026-11-30); azure-pipelines.yml:628-636 | Source integrity is "pinned commit" only. | open (upstream) | 2026-11-30 |
| UD-003 | Vendored browser libraries with known advisories, invisible to image scanners (no `package.json`): Handlebars 3.0.3 (4 CRITICAL and 5 HIGH per OSV), Moment 2.10.6 (2 HIGH), DataTables 1.10.13 (1 HIGH), Bootstrap 3.3.4 (7 MODERATE). | `src/Jackett.Common/Content/libs/*` file headers; api.osv.dev query, 2026-11-30 | Run in the browser, not in the container; the Handlebars criticals mostly need attacker-controlled templates. Not gated because the scan cannot see them; recorded here instead of hidden. | open (upstream), decision on gating pending (see README open questions) | 2026-11-30 |
| UD-004 | Upstream commits no NuGet lock file, `global.json` or `nuget.config`; csproj files changed 13 times in 90 days against 94 releases. | `find` over the upstream tree; commits API | Locked restore fails when a bump changes a `PackageReference` until `scripts/gen-lock.sh` is run (KD-003). | accepted | 2026-11-30 |
| UD-005 | `Mono.Posix` 7.1.0-final.1.21458.1 includes a prebuilt `libMono.Unix.so` from NuGet, not built from source. Its only caller is `FilePermissionService.MakeFileExecutable`, reached only from the updater, which `--NoUpdates` disables. | `src/Jackett.Common/Services/UpdateService.cs:81-83,307-328` | A carried prebuilt binary in the image; unreachable at runtime. | accepted | 2026-11-30 |
| UD-006 | Indexer definitions (590 YAML files) ship inside each release, so site fixes reach this image only after the 7-day release age plus the weekly Renovate schedule. | `Definitions/` in the published app | Indexer breakage can persist 7 to 14 days after upstream fixes it. | accepted; shortening the age needs a standard amendment, not a local override | 2026-11-30 |
| UD-007 | Two NuGet packages ship no licence text and no SPDX expression: FlareSolverrSharp 4.0.0 (licenseUrl to a floating `master` LICENSE, no copyright) and DotNet4.SocksProxy 1.4.0.1 (licenseUrl to a README). AngleSharp.Xml, MimeMapping and BencodeNET declare a licence but no copyright line. | nuspec files on api.nuget.org (checked 2026-11-30); `licenses/nuget-supplied/` | Resolved in the image: FlareSolverrSharp carries the MIT LICENSE of the commit its nuspec pins (86027526c27c, copyright Diego Heras and Alexandre Beloin); DotNet4.SocksProxy carries its README's GPL grant as the licence basis, which fits the GPL-2.0 image. The others carry the SPDX text without a holder line. `scripts/collect-licenses.sh` fails any other package without a licence text. | accepted (upstream packages remain unlicensed in-package; no exception needed) | 2026-11-30 |
| UD-008 | Tagify has no version, header or copyright in the vendored file, so the shipped notice is upstream `master` (MIT plus a no-rebranding clause) and may differ from the vendored version. | `src/Jackett.Common/Content/libs/tagify.min.js`; `licenses/js/tagify.LICENSE` | The notice might not be byte-exact for the vendored version. | open (upstream) | 2026-11-30 |
| KD-001 | No `HEALTHCHECK`: STANDARD 9.1 says SHOULD use the app binary, but Jackett has no probe mode and the image has no shell or curl. | `src/Jackett.Common/Models/Config/ConsoleOptions.cs` has no health flag | Orchestrators cannot see liveness from the image alone; the smoke test probes `/health`. | accepted | 2026-11-30 |

## Deviations from STANDARD.md

None. `hardening.yaml` `exceptions` is empty.

| ID | Defect | Evidence (file:line or run URL) | Impact | Status | Since |
| --- | --- | --- | --- | --- | --- |

## Known gaps and unobserved claims

These are not exceptions to a checked rule.

| ID | Defect | Evidence (file:line or run URL) | Impact | Status | Since |
| --- | --- | --- | --- | --- | --- |
| KD-002 | Renovate preset reference and the caller `# vX.Y.Z` comments use `v0.0.0`: the central repo has no release tag yet and its PR is not merged. Workflows are pinned to central PR-branch head `95b140a1f87e5d61e8f87c9a2d9cecb8a5322592`, not a commit on central `main` (checker C03 online flags this, so `lint / result` is expected red). | `.github/workflows/*.yml`, `renovate.json` | Renovate cannot resolve the preset, so patch automation is inactive until central is merged and tagged; repin then. | open, blocked on central PR; `zizmor` (ref-version-mismatch on the `# v0.0.0` comments) and checker C03 stay red until the callers are re-pinned to a real central tag | 2026-11-30 |
| KD-003 | Lock-file drift is not fully automated: when a Renovate PR changes a `PackageReference`, `dotnet restore --locked-mode` fails and a human runs `scripts/gen-lock.sh` (inside the pinned DHI SDK image) and pushes the result to the PR branch. Expected about twice a month. | `scripts/gen-lock.sh`, `scripts/dotnet-restore.sh` | A red Renovate PR needs manual action; nothing unlocked ever restores. | accepted, central decision pending | 2026-11-30 |
| KD-004 | The build base is `dhi.io/dotnet:...-sdk-debian13`, not a `-dev` tag (DHI names its .NET build images `-sdk`), and the clone stage uses `dhi.io/git:...-dev`. Both are DHI images covered by the verify-bases gate. | `Dockerfile` | STANDARD 6.1's "SHOULD use -dev" does not literally match. | accepted | 2026-11-30 |
| KD-005 | `USER 99:100` is chosen to match Unraid's `nobody:users`; that the existing hotio `/config` volume on the target host is owned by 99:100 was not verified (no host access). | `hardening.yaml` | A cutover may need a one-time chown of `/config`. | open, user to confirm | 2026-11-30 |
| KD-006 | Upstream's GPL-2.0 text carries no "or later" statement in source headers; the image label uses `GPL-2.0-only` as the conservative reading. | `grep` for "GNU General Public" and "any later version" in `src` returned nothing | Label may under-state the licence. | open | 2026-11-30 |
| KD-007 | Read-only rootfs operation is observed only through the smoke job (both arches) of the PR CI run; the SLSA level is "designed for L3, not observed" until the first main-branch publish is verified. | `docs/SLSA.md`; PR CI runs | Smoke passing is evidence for the hardened flags, not for provenance. | open | 2026-11-30 |
