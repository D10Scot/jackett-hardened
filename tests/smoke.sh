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
echo "smoke.sh: ok"
