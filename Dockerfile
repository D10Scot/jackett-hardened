# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
# renovate: datasource=github-tags depName=Jackett/Jackett versioning=semver
ARG APP_VERSION=v0.25.57
ARG APP_COMMIT=4ff11ca6dc23d5b975773086286c493036e368e1

# Stage 1: fetch the pinned upstream source and fail unless the tag still resolves to APP_COMMIT (upstream tags are
# lightweight and unsigned, so the commit pin is the integrity anchor). Also cut the GPLv2 source archive that ships in the image.
FROM dhi.io/git:2.47.3-debian13-dev@sha256:b5216e78df3feb3c90b50090d6c4e5ea20a7c57b48b20b0dc3e40a87528dae27 AS src
ARG APP_VERSION
ARG APP_COMMIT
WORKDIR /src
RUN git clone --depth 1 --branch "${APP_VERSION}" https://github.com/Jackett/Jackett.git . \
 && test "$(git rev-parse HEAD)" = "${APP_COMMIT}" \
 && git archive --format=zip --prefix="jackett-${APP_VERSION}/" -o /jackett-source.zip HEAD \
 && rm -rf .git

# Stage 2: framework-dependent publish of the server only (no updater, service, tray or tests). The runtime comes from the
# DHI aspnetcore base, not from NuGet runtime packs. Restore is locked: locks/*.packages.lock.json carry the NuGet content
# hashes (upstream commits no lock files); regenerate with scripts/gen-lock.sh.
FROM dhi.io/dotnet:10.0.404-sdk-debian13@sha256:fec03c2ba2c540a9e29f91c77ac3acf9cbe5cf8b3f14f4ab55193af92a159c7f AS build
ARG APP_VERSION
ARG APP_COMMIT
ARG TARGETARCH
ENV DOTNET_CLI_TELEMETRY_OPTOUT=1 DOTNET_NOLOGO=1 DOTNET_NUGET_SIGNATURE_VERIFICATION=true NUGET_PACKAGES=/nuget
WORKDIR /src
COPY --from=src /src/ /src/
COPY locks/Jackett.Server.packages.lock.json /src/src/Jackett.Server/packages.lock.json
COPY locks/Jackett.Common.packages.lock.json /src/src/Jackett.Common/packages.lock.json
COPY locks/DateTimeRoutines.packages.lock.json /src/src/DateTimeRoutines/packages.lock.json
COPY scripts/dotnet-restore.sh /scripts/dotnet-restore.sh
RUN /scripts/dotnet-restore.sh /src locked
# Portable (RID-less) publish: one lock file set serves both arches. Only the matching linux native assets are kept.
RUN case "${TARGETARCH}" in amd64) rid=linux-x64 ;; arm64) rid=linux-arm64 ;; *) echo "unsupported arch ${TARGETARCH}" >&2; exit 1 ;; esac \
 && v="${APP_VERSION#v}" \
 && dotnet publish src/Jackett.Server/Jackett.Server.csproj -c Release -f net10.0 --self-contained false --no-restore \
    "-p:TargetFrameworks=net10.0" \
    "-p:Version=${v}" "-p:AssemblyVersion=${v}" "-p:FileVersion=${v}" "-p:InformationalVersion=${v}" \
    -p:Deterministic=true -p:ContinuousIntegrationBuild=true -o /out/app \
 && test -s /out/app/jackett.dll \
 && find /out/app/runtimes -mindepth 1 -maxdepth 1 ! -name "${rid}" -exec rm -rf {} + \
 && rm -f /out/app/*.pdb /out/app/web.config \
 && find /out/app/runtimes -type f > /out/app-native-files.txt
# Licence notices of every restored NuGet package (STANDARD 9.1), the GPLv2 source-offer text, and the empty volume mount point.
RUN mkdir -p /out/licenses /out/rootfs/config /out/doc \
 && find /nuget -type f \( -iname 'LICENSE*' -o -iname 'LICENCE*' -o -iname 'NOTICE*' -o -iname 'COPYING*' -o -name '*.nuspec' \) > /tmp/lics \
 && while read -r f; do install -D -m 0444 "${f}" "/out/licenses/${f#/nuget/}"; done < /tmp/lics \
 && printf '%s\n' \
    "Jackett ${APP_VERSION} is licensed under the GNU General Public License, version 2 (see LICENSE)." \
    "" \
    "Complete corresponding source, as accompanying this image (GPLv2 section 3(a)):" \
    "  source/jackett-${APP_VERSION}-source.zip    the upstream tree at commit ${APP_COMMIT}" \
    "  build/                                      the Dockerfile, scripts, NuGet lock files and hardening.yaml used to build this image" \
    "" \
    "Upstream: https://github.com/Jackett/Jackett/tree/${APP_COMMIT}" \
    "Packaging: https://github.com/D10Scot/jackett-hardened (the exact packaging commit is in the signed provenance of this image)." \
    "" \
    "Written offer (GPLv2 section 3(b)): for at least three years from the date of publication of this image, the same" \
    "source is available from the URLs above, or on request via a GitHub issue at the packaging repository." \
    > /out/doc/SOURCE.txt

FROM dhi.io/aspnetcore:10.0.15-debian13@sha256:0f83acf55ac7499c9b46111fac6f8753ffdfec5809e115154866b9ec5311492a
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
COPY --chown=99:100 Dockerfile hardening.yaml /usr/share/doc/jackett/build/
COPY --chown=99:100 scripts/ /usr/share/doc/jackett/build/scripts/
COPY --chown=99:100 locks/ /usr/share/doc/jackett/build/locks/
USER 99:100
WORKDIR /app
ENV HOME=/tmp TZ=UTC DOTNET_EnableDiagnostics=0
EXPOSE 9117
ENTRYPOINT ["/opt/dotnet/dotnet", "/app/jackett.dll", "--NoRestart", "--NoUpdates", "--ListenPublic", "--DataFolder=/config"]
