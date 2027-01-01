#!/usr/bin/env bash
set -euo pipefail
if [[ ! -f "$ORDS_CONFIG/databases/default/pool.xml" ]]; then
    printf '%s\n' "$ORACLE_PASSWORD" "$ORDS_PASSWORD" | ords install \
        --admin-user SYS --db-hostname db --db-port 1521 --db-servicename FREEPDB1 \
        --password-stdin --proxy-user --feature-sdw false --feature-rest-enabled-sql false
fi
# Local loopback demo only. Require TLS for any shared deployment.
ords config set security.verifySSL false
exec ords serve --port 8181
