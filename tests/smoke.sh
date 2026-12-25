#!/usr/bin/env bash
# Extra probes run by the central smoke job: IMAGE, CONTAINER and PORTS are set; no secrets are available.
set -euo pipefail
base="http://127.0.0.1:9117"
# Dashboard is behind a cookie flow even without an admin password (Login -> TestCookie -> Login?cookiesChecked=1 -> Dashboard),
# so follow redirects with a cookie jar (flow read from UIController.cs; the first CI sample showed 302 without it).
jar=$(mktemp)
trap 'rm -f "${jar}"' EXIT
code=$(curl -s -L --max-redirs 8 -c "${jar}" -b "${jar}" -o /dev/null -w '%{http_code} %{url_effective}' "${base}/UI/Dashboard")
echo "smoke.sh: dashboard flow ended at: ${code}"
case "${code}" in "200 "*/UI/Dashboard) ;; *) echo "smoke.sh: dashboard flow did not end with 200 at /UI/Dashboard: ${code}" >&2; exit 1 ;; esac
body=$(curl -fsS "${base}/health")
case "${body}" in *OK*) ;; *) echo "smoke.sh: /health body did not contain OK: ${body}" >&2; exit 1 ;; esac
# the app must have created its settings in the /config volume (proves --DataFolder=/config and UID 99:100 write access)
docker cp "${CONTAINER}:/config/ServerConfig.json" - | tar -tf - | grep -q 'ServerConfig.json' \
  || { echo "smoke.sh: /config/ServerConfig.json was not created in the volume" >&2; exit 1; }
# a read-only rootfs plus tmpfs/volume means the container layer must hold no changes at all
diff_out=$(docker diff "${CONTAINER}")
if [ -n "${diff_out}" ]; then echo "smoke.sh: unexpected writes to the container filesystem:" >&2; echo "${diff_out}" >&2; exit 1; fi
# the self-updater must stay disabled (--NoUpdates): the process command line is the contract
docker inspect "${CONTAINER}" --format '{{json .Config.Entrypoint}}' | grep -q -- '--NoUpdates' \
  || { echo "smoke.sh: --NoUpdates missing from the entrypoint" >&2; exit 1; }
# /health answers 200 with no indexers at all, so assert what was loaded and which version is running, from the startup log
want=$(sed -n 's/^ARG APP_VERSION=//p' "$(dirname "${BASH_SOURCE[0]}")/../Dockerfile")
[ -n "${want}" ] || { echo "smoke.sh: no ARG APP_VERSION found in the Dockerfile" >&2; exit 1; }
for _ in $(seq 1 30); do
  logs=$(docker logs "${CONTAINER}" 2>&1)
  case "${logs}" in *"indexers in total"*) break ;; esac
  sleep 1
done
running=$(sed -n 's/.* Starting Jackett \(v[0-9.]*\).*/\1/p' <<<"${logs}" | tail -n 1)
[ "${running}" = "${want}" ] || { echo "smoke.sh: running version '${running}' is not the pinned APP_VERSION '${want}'" >&2; exit 1; }
# floors well under the counts at v0.25.242 (589 Cardigann, 64 native): they catch a missing set, not one lost indexer
for floor in Cardigann:500 Native:50; do
  kind=${floor%:*}; min=${floor#*:}
  count=$(sed -n "s/.* Loaded \([0-9]*\) ${kind} indexers\..*/\1/p" <<<"${logs}" | tail -n 1)
  [ "${count:-0}" -ge "${min}" ] || { echo "smoke.sh: loaded ${count:-no count of} ${kind} indexers, expected at least ${min}" >&2; exit 1; }
done
echo "smoke.sh: Jackett ${running}, indexer counts above the floors"
echo "smoke.sh: ok"
