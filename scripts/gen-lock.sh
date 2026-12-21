#!/usr/bin/env bash
# Regenerate locks/<project>/packages.lock.json for the APP_VERSION/APP_COMMIT pinned in the Dockerfile, inside the same
# digest-pinned DHI images the build uses. Run when a Renovate bump PR fails `dotnet restore --locked-mode`.
# Needs: docker, already logged in to dhi.io (use a throwaway DOCKER_CONFIG; the token is never written here).
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
df="${root}/Dockerfile"
ver=$(sed -n 's/^ARG APP_VERSION=//p' "${df}")
commit=$(sed -n 's/^ARG APP_COMMIT=//p' "${df}")
git_img=$(sed -n 's/^FROM \(dhi.io\/git:[^ ]*\) AS src$/\1/p' "${df}")
sdk_img=$(sed -n 's/^FROM \(dhi.io\/dotnet:[^ ]*\) AS build$/\1/p' "${df}")
[ -n "${ver}" ] && [ -n "${commit}" ] && [ -n "${git_img}" ] && [ -n "${sdk_img}" ] || { echo "could not parse Dockerfile pins" >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
docker run --rm --entrypoint "" -v "${work}:/work" "${git_img}" sh -c \
  "git clone --depth 1 --branch '${ver}' https://github.com/Jackett/Jackett.git /work/src && test \"\$(git -C /work/src rev-parse HEAD)\" = '${commit}'"
docker run --rm --entrypoint "" -v "${work}:/work" -v "${root}/scripts:/scripts:ro" \
  -e DOTNET_CLI_TELEMETRY_OPTOUT=1 -e DOTNET_NOLOGO=1 -e DOTNET_NUGET_SIGNATURE_VERIFICATION=true \
  "${sdk_img}" /scripts/dotnet-restore.sh /work/src generate
mkdir -p "${root}/locks"
for p in Jackett.Server Jackett.Common DateTimeRoutines; do
  mkdir -p "${root}/locks/${p}"
  cp "${work}/src/src/${p}/packages.lock.json" "${root}/locks/${p}/packages.lock.json"
done
echo "locks regenerated for ${ver} (${commit})"
