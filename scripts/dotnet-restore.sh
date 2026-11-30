#!/usr/bin/env bash
# Single source of the restore properties. Used by the Dockerfile (locked) and by scripts/gen-lock.sh (regenerate).
# The lock files record the restore graph for exactly these properties; any change here needs regenerated locks.
#   usage: dotnet-restore.sh <upstream-src-dir> locked|generate
set -euo pipefail
src=${1:?upstream source dir}
mode=${2:?locked|generate}
cd "${src}"
common=(src/Jackett.Server/Jackett.Server.csproj
  --source https://api.nuget.org/v3/index.json
  "-p:TargetFrameworks=net10.0"
  "-p:RestorePackagesWithLockFile=true")
case "${mode}" in
  locked)   dotnet restore "${common[@]}" --locked-mode ;;
  generate) dotnet restore "${common[@]}" --force-evaluate ;;
  *) echo "mode must be locked or generate" >&2; exit 2 ;;
esac
