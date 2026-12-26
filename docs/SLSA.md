# SLSA statement

- **Mode:** S (source build). Upstream is public GPL-2.0 C#/.NET source. DHI has no jackett image (Mode W impossible: `dhi.io/jackett` returns 404) and upstream's release tarballs carry no checksum, signature or attestation (Mode R would be strictly weaker and would ship upstream's self-contained runtime).
- **SLSA claim:** Designed for L3, not observed: the published image's signature, provenance and SBOMs verify, but claiming L3 is the repository owner's decision, not yet made.
  What has been verified is listed below.
- **Verified on the first published image** (2026-12-26, `ghcr.io/d10scot/jackett@sha256:c3e08a2c2cdbc835b6d970ef6ac2998b88f55f9c0a6989745c8891ba60522194`,
  build run [51934180963](https://github.com/D10Scot/jackett-hardened/actions/runs/51934180963)):
  - cosign signature on the index;
  - SLSA provenance on the index: signer `D10Scot/hardened-images/.github/workflows/publish-image.yml` at
    `d51fee34dd3a6a018070d9a54e611533af68d0ba`, source ref `refs/heads/main`, source digest
    `39527496ebcfa6177e8df61a8b67c403d93512cd`, GitHub-hosted runner;
  - SPDX SBOM attestations on the amd64 and arm64 manifests;
  - anonymous pull.
- **Upstream assurance:** DHI base images (`dhi.io/git` for the clone, `dhi.io/dotnet` SDK for the build, `dhi.io/aspnetcore` for the runtime) are checked on every build against their SLSA Build L3 provenance and verification summary (see the `verify-bases` job summary). The upstream project is pinned by commit (`APP_COMMIT`; the build fails if tag `APP_VERSION` stops resolving to it). Upstream tags are lightweight and unsigned, release commits are unsigned, there are no GitHub attestations and no checksum file: upstream source integrity is "pinned commit" only, and upstream makes no SLSA claim (OpenSSF Scorecard 4.5 on 2026-11-23, Signed-Releases 0, Pinned-Dependencies 0). The NuGet lock files and the upstream project files are also scanned with OSV-Scanner on every build.
- **Dependencies:** NuGet packages restore with `dotnet restore --locked-mode` against lock files committed in `locks/` (upstream commits none), so every package version and SHA-512 content hash is pinned; NuGet repository-signature verification is forced on (`DOTNET_NUGET_SIGNATURE_VERIFICATION=true`). Build-time trust, not an SLSA claim.
- **Why not a higher mode:** Mode S is the highest. The application is framework-dependent: the .NET runtime comes from the DHI aspnetcore image (DHI L3), not from upstream's NuGet runtime packs.
- **Carried prebuilt:** `Mono.Posix` 7.1.0-final.1.21458.1 ships a prebuilt `libMono.Unix.so` from NuGet that is not built from source here (dead code under `--NoUpdates`, see known-defects UD-005).
- **Deviations:** see [known-defects.md](known-defects.md).

Signing and attestation happen only inside `D10Scot/hardened-images/.github/workflows/publish-image.yml`,
on GitHub-hosted runners, keyless via GitHub OIDC. This repository can influence the build only
through the declared inputs of that workflow.
