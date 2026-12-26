# Security Policy

## Reporting a vulnerability

Do not open a public issue. Use GitHub private vulnerability reporting:
<https://github.com/D10Scot/jackett-hardened/security/advisories/new>

## Supported tags

| Tag | Meaning |
| --- | --- |
| `latest` | Newest build of the newest packaged upstream version. |
| `<version>` | Rolling for that upstream version, rebuilt weekly. |
| `<version>-<shortsha>` | One per commit of this repository; immutable. |

No image has been published yet. Central Renovate makes real changes since central v0.3.0, but it only runs on repositories
with `hardening.yaml` on their default branch, so it does not reach this one until the first merge.

Pin by digest. Tags are conveniences. The image is rebuilt weekly (Mondays 03:00 UTC) and rescanned
weekly (Mondays 05:00 UTC); a fixable HIGH or CRITICAL finding opens an issue labelled `cve`.

How to verify an image: see [docs/VERIFY.md](docs/VERIFY.md).
