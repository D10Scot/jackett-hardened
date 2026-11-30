#!/usr/bin/env bash
# Extra probes run by the central smoke job: IMAGE, CONTAINER and PORTS are set; no secrets are available.
set -euo pipefail
base="http://127.0.0.1:9117"
code=$(curl -s -o /dev/null -w '%{http_code}' "${base}/UI/Dashboard")
[ "${code}" = "200" ] || { echo "smoke.sh: GET /UI/Dashboard returned ${code}, expected 200" >&2; exit 1; }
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
