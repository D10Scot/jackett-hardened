# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# renovate: datasource=github-tags depName=Jackett/Jackett versioning=semver
ARG APP_VERSION=v0.25.126
ARG APP_COMMIT=e4d2bd7f416f183f2aa690bc297735f9b3d6e5d5

# Stage 1: fetch the pinned upstream source and fail unless the tag still resolves to APP_COMMIT (upstream tags are
# lightweight and unsigned, so the commit pin is the integrity anchor). Also cut the GPLv2 source archive that ships in the image.
FROM dhi.io/git:2.47.3-debian13-dev@sha256:d52850df4b7ebfb2e9fbd4c22c7fb3d5b9a557bf3d9ae08694b1977d0b42db98 AS src
ARG APP_VERSION
ARG APP_COMMIT
WORKDIR /src
RUN git clone --depth 1 --branch "${APP_VERSION}" https://github.com/Jackett/Jackett.git . \
 && { test "$(git rev-parse HEAD)" = "${APP_COMMIT}" || { echo "APP_COMMIT mismatch: tag ${APP_VERSION} resolves to $(git rev-parse HEAD), pinned ${APP_COMMIT}" >&2; exit 1; }; } \
 && git archive --format=zip --prefix="jackett-${APP_VERSION}/" -o /jackett-source.zip HEAD \
 && rm -rf .git

# Stage 2: framework-dependent publish of the server only (no updater, service, tray or tests). The runtime comes from the
# DHI aspnetcore base, not from NuGet runtime packs. Restore is locked: locks/<project>/packages.lock.json carry the NuGet content
# hashes (upstream commits no lock files); regenerate with scripts/gen-lock.sh.
FROM dhi.io/dotnet:10.0.405-sdk-debian13@sha256:4a734644e31c0578132757a39745e93f9df036e2715db8e26dfa0382e6786e71 AS build
ARG APP_VERSION
ARG APP_COMMIT
ARG TARGETARCH
# NUGET_CERT_REVOCATION_MODE=offline: the build's egress policy refuses the CRL/OCSP hosts, and online checks only timed out (known-defects KD-010).
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_NUGET_SIGNATURE_VERIFICATION=true NUGET_CERT_REVOCATION_MODE=offline NUGET_PACKAGES=/nuget
WORKDIR /src
COPY --from=src /src/ /src/
COPY locks/Jackett.Server/packages.lock.json /src/src/Jackett.Server/packages.lock.json
COPY locks/Jackett.Common/packages.lock.json /src/src/Jackett.Common/packages.lock.json
COPY locks/DateTimeRoutines/packages.lock.json /src/src/DateTimeRoutines/packages.lock.json
COPY scripts/dotnet-restore.sh /scripts/dotnet-restore.sh
RUN /scripts/dotnet-restore.sh /src locked
# Portable (RID-less) publish: one lock file set serves both arches. Only the matching linux native assets are kept.
RUN case "${TARGETARCH}" in amd64) rid=linux-x64 ;; arm64) rid=linux-arm64 ;; *) echo "unsupported arch ${TARGETARCH}" >&2; exit 1 ;; esac \
 && v="${APP_VERSION#v}" \
 && dotnet publish src/Jackett.Server/Jackett.Server.csproj -c Release -f net10.0 --self-contained false --no-restore \
    "-p:TargetFrameworks=net10.0" \
    "-p:Version=${v}" "-p:AssemblyVersion=${v}" "-p:FileVersion=${v}" "-p:InformationalVersion=${v}" \
    -p:Deterministic=true -p:ContinuousIntegrationBuild=true -o /out/app \
 && { test -s /out/app/jackett.dll || { echo "publish produced no /out/app/jackett.dll" >&2; exit 1; }; } \
 && find /out/app/runtimes -mindepth 1 -maxdepth 1 ! -name "${rid}" -exec rm -rf {} + \
 && rm -f /out/app/*.pdb /out/app/web.config
# Licence notices of every restored NuGet package (STANDARD 9.1): a shipped licence file, else the SPDX text from licenses/spdx plus the
# nuspec copyright. scripts/collect-licenses.sh fails the build for a package with no licence text that is not in licenses/nuget-exceptions.txt.
COPY scripts/collect-licenses.sh /scripts/collect-licenses.sh
COPY licenses/ /licenses/
COPY docs/third-party-js.md /docs/third-party-js.md
COPY scripts/check-js-licenses.sh /scripts/check-js-licenses.sh
RUN /scripts/check-js-licenses.sh /docs/third-party-js.md /licenses/js /out/app/Content /licenses/web-assets-own.txt \
 && mkdir -p /out/licenses /out/rootfs/config /out/doc \
 && /scripts/collect-licenses.sh /nuget /licenses/spdx /licenses/nuget-exceptions.txt /out/licenses \
 && printf '%s\n' \
    "Jackett ${APP_VERSION} is licensed under the GNU General Public License, version 2 (see LICENSE)." \
    "" \
    "Complete corresponding source, as accompanying this image (GPLv2 section 3(a)):" \
    "  source/jackett-${APP_VERSION}-source.zip    the upstream tree at commit ${APP_COMMIT}" \
    "  build/                                      the Dockerfile, scripts, NuGet lock files, licence files, docs/third-party-js.md and hardening.yaml used to build this image" \
    "" \
    "Upstream: https://github.com/Jackett/Jackett/tree/${APP_COMMIT}" \
    "Packaging: https://github.com/D10Scot/jackett-hardened (the exact packaging commit is in the signed provenance of this image)." \
    "" \
    "Written offer (GPLv2 section 3(b)): for at least three years from the date of publication of this image, the same" \
    "source is available from the URLs above, or on request via a GitHub issue at the packaging repository." \
    > /out/doc/SOURCE.txt

FROM dhi.io/aspnetcore:10.0.16-debian13@sha256:e6e78047cc75887e73e2bf5f46be890244da32f93fff9c5f6bb2afe459f49fd0
ARG APP_VERSION
ARG APP_COMMIT
LABEL org.opencontainers.image.source="https://github.com/D10Scot/jackett-hardened" \
      org.opencontainers.image.title="jackett" \
      org.opencontainers.image.licenses="GPL-2.0-only" \
      org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.revision="${APP_COMMIT}"
COPY --from=build --chown=99:100 /out/app/ /app/
COPY --from=build --chown=99:100 /out/rootfs/ /
COPY --from=build --chown=99:100 /src/LICENSE /usr/share/doc/jackett/LICENSE
COPY --from=build --chown=99:100 /out/doc/SOURCE.txt /usr/share/doc/jackett/SOURCE.txt
COPY --from=src --chown=99:100 /jackett-source.zip /usr/share/doc/jackett/source/jackett-${APP_VERSION}-source.zip
COPY --from=build --chown=99:100 /out/licenses/ /usr/share/doc/jackett/third-party-nuget/
COPY --chown=99:100 docs/third-party-js.md /usr/share/doc/jackett/third-party-js.md
COPY --chown=99:100 licenses/js/ /usr/share/doc/jackett/third-party-js/
COPY --chown=99:100 Dockerfile hardening.yaml /usr/share/doc/jackett/build/
COPY --chown=99:100 scripts/ /usr/share/doc/jackett/build/scripts/
COPY --chown=99:100 locks/ /usr/share/doc/jackett/build/locks/
COPY --chown=99:100 licenses/ /usr/share/doc/jackett/build/licenses/
COPY --chown=99:100 docs/third-party-js.md /usr/share/doc/jackett/build/docs/
USER 99:100
WORKDIR /app
ENV HOME=/tmp TZ=UTC DOTNET_EnableDiagnostics=0
EXPOSE 9117
ENTRYPOINT ["/opt/dotnet/dotnet", "/app/jackett.dll", "--NoRestart", "--NoUpdates", "--ListenPublic", "--DataFolder=/config"]
