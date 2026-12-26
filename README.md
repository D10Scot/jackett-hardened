# jackett-hardened

- **Mode:** S (source build)
- **SLSA claim:** Designed for L3, not observed: the published image's signature, provenance and SBOMs verify, but claiming L3 is the repository owner's decision, not yet made.
- **Image:** `ghcr.io/d10scot/jackett`

Hardened, rebuilt-from-source packaging of [Jackett/Jackett](https://github.com/Jackett/Jackett), built by the
central pipeline in [D10Scot/hardened-images](https://github.com/D10Scot/hardened-images).
Runs as `99:100` on a read-only root filesystem with all capabilities dropped. The .NET runtime comes from the
Docker Hardened Images `aspnetcore` base; Jackett itself is compiled here from the pinned upstream commit with
locked NuGet restore (not upstream's self-contained binaries).

## Status

The first image was published from `main` at `3952749` (build run [51934180963](https://github.com/D10Scot/jackett-hardened/actions/runs/51934180963), amd64 and arm64):

`ghcr.io/d10scot/jackett@sha256:c3e08a2c2cdbc835b6d970ef6ac2998b88f55f9c0a6989745c8891ba60522194`

It was tagged `latest`, `0.25.242` and `0.25.242-3952749`. On 2026-12-26 its signature, provenance and per-platform SPDX SBOMs
verified, and it could be pulled anonymously. A later build moves the `latest` and version tags, so pin and verify by digest.
The repository owner waived the rest of the 7-day release age of v0.25.242 on 2026-12-26, because this was the first release.

## Run

```bash
docker run -d --name jackett \
  --read-only \
  -v jackett-config:/config \
  --tmpfs /tmp:size=64m,mode=1777 \
  --cap-drop ALL \
  --security-opt no-new-privileges=true \
  --user 99:100 \
  -p 127.0.0.1:9117:9117 \
  ghcr.io/d10scot/jackett:latest
```

Data lives in `/config` directly (`ServerConfig.json`, `Indexers/`, `DataProtection/`), which is the hotio layout. Jackett has
**no admin password by default**: set one in the UI at first start and keep 9117 off untrusted networks.
The image starts Jackett with `--NoUpdates --NoRestart --ListenPublic --DataFolder=/config`; self-update is disabled and a
read-only rootfs would block it anyway. Update by pulling a new image.

## Compose

```yaml
services:
  jackett:
    image: ghcr.io/d10scot/jackett:latest
    read_only: true
    user: "99:100"
    cap_drop: [ALL]
    security_opt:
      - "no-new-privileges:true"
    tmpfs:
      - "/tmp:size=64m,mode=1777"
    volumes:
      - "jackett-config:/config"
    ports:
      - "127.0.0.1:9117:9117"
volumes:
  "jackett-config":
```

Verify before running: [docs/VERIFY.md](docs/VERIFY.md).

## Moving from the hotio image

The container runs as `99:100`, and the whole existing config must belong to that user.

1. Stop the old container.
2. `chown -R 99:100 <path to the existing config>`
3. Start this image with that directory mounted at `/config`.
4. Change a setting in the UI, restart the container and confirm that the change is still there.

Do not rely on `/health` to tell you the move worked: Jackett may start without your settings.

## How patches arrive

The central self-hosted Renovate is set to open
pull requests here (shared preset `renovate/image.json`) for base digests, the upstream version and GitHub Actions; none has
been observed yet. New branches are opened on Mondays (UTC). Ordinary updates wait out a 7-day minimum release age; Docker
Hardened Image digests and security updates that Renovate recognises do not. For the Jackett version, as read in the source of Renovate 44.264.1 (not observed in a run), the age is counted from the
later of the tagged commit's date and the release's publish time (the commit date alone if a tag has no release). Base digest bumps automerge once the required checks are green. New Jackett versions do not: for now
each one waits for the owner's approval (a rule in `renovate.json`). Action and security bumps also wait for review. Upstream releases about daily, so this image runs at least a week behind it, and longer
until a bump is approved (indexer fixes arrive with that lag).
When a bump changes a NuGet `PackageReference`, locked restore fails on the PR: run `scripts/gen-lock.sh` and push the
regenerated `locks/` to the PR branch (known defect KD-003). If FlareSolverrSharp moved, also add its licence text for the new
version under `licenses/nuget-supplied/`, with its hash in `licenses/SOURCES.txt`.

Every input is pinned, so the weekly rebuild does not pick up new versions by itself.

## Differences from the upstream images

- No shell, `curl` or package manager in the image. Jackett needs none.
- Updater, Windows service and tray projects are not built or shipped.
- Runs as `99:100`, read-only root filesystem, no capabilities, `/tmp` is a 64 MiB tmpfs.
- No `HEALTHCHECK` (no probe mode in the binary); `GET /health` is available for external probes.
- Vendored browser libraries in the UI have known advisories that scanners cannot see; see `docs/known-defects.md` UD-003.

## Open questions for the maintainer

1. Confirm the PUID:PGID that owns the existing `/config` on the target host (99:100 assumed, KD-005).
2. Feed the vendored JS libraries (UD-003) to the scan gate (turns it red until reasoned exceptions are approved) or keep them recorded only?

## Licence and source

The packaging in this repository is GPL-2.0 ([LICENSE](LICENSE)), the same licence as upstream.
Upstream [Jackett/Jackett](https://github.com/Jackett/Jackett) is licensed under the GNU General Public License v2
(`GPL-2.0`; source headers do not say "only" or "or later", so the image label reads `GPL-2.0-only`).
Distributing the image binary carries the GPLv2 section 3 obligation to provide the complete corresponding source.
This image satisfies it by carrying the source with the binary, under `/usr/share/doc/jackett/`:

- `LICENSE` (GPLv2 text) and `SOURCE.txt` (exact commit URLs and a written offer);
- `source/jackett-<version>-source.zip`, the upstream tree at the pinned commit;
- `build/` with the Dockerfile, scripts, NuGet lock files, licence files, `docs/third-party-js.md` and `hardening.yaml` used to build it (the "scripts used to control compilation");
- `third-party-nuget/` (licence and `.nuspec` of each restored NuGet package) and `third-party-js.md` plus `third-party-js/` (licence texts for the vendored
  browser libraries, whose licence headers also remain inside the files).

This is not legal advice.
