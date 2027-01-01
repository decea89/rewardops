#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Only simple local passwords are accepted in SQL*Plus substitution variables.
while IFS='=' read -r key value; do
    value=${value%$'\r'}
    case "$key" in
        ORACLE_PASSWORD|REWARDOPS_PASSWORD|UT_PASSWORD|ORDS_PASSWORD)
            [[ "$value" =~ ^[A-Za-z][A-Za-z0-9_]{9,29}$ ]] || { echo "Invalid $key"; exit 1; }
            export "$key=$value" ;;
    esac
done < .env
export REWARDOPS_CONNECTION="User Id=rewardops;Password=$REWARDOPS_PASSWORD;Data Source=localhost:1521/FREEPDB1"
export MSYS_NO_PATHCONV=1

sql() {
    local login="rewardops/$REWARDOPS_PASSWORD@//localhost/FREEPDB1"
    if [[ $1 == sys ]]; then
        login=$'/ as sysdba\nALTER SESSION SET CONTAINER = FREEPDB1;'
    fi
    docker compose exec -T -w "${3:-/work}" db sqlplus -s -L /nolog <<SQL
WHENEVER OSERROR EXIT FAILURE
WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET VERIFY OFF
CONNECT $login
$2
EXIT
SQL
}

install_ut() {
    mkdir -p artifacts
    curl -fsSL --retry 3 https://github.com/utPLSQL/utPLSQL/releases/download/v3.2.4/utPLSQL.tar.gz -o artifacts/ut.tar.gz
    echo "1b6acc6f3a8f4f54fd17e29fabf880551ad57131062e5205724cb7d609bea054  artifacts/ut.tar.gz" | sha256sum -c -
    docker compose exec -T db tar -xz -C /tmp < artifacts/ut.tar.gz
    sql sys "@/tmp/utPLSQL/source/install_headless.sql ut3 $UT_PASSWORD users" /tmp/utPLSQL/source > artifacts/ut-install.log
    sql app 'SELECT ut.version() FROM dual;'
}

run() {
    case "$1" in
        up) docker compose up -d --wait db ;;
        down) docker compose --profile ords down ;;
        install)
            sql sys "@/work/00_setup/user.sql $REWARDOPS_PASSWORD"
            sql app '@/work/install.sql'
            if ! sql app 'SELECT ut.version() FROM dual;' >/dev/null; then install_ut; fi ;;
        seed) sql app '@/work/05_seed/seed.sql' ;;
        uninstall) sql app '@/work/uninstall.sql' ;;
        test-db)
            mkdir -p artifacts
            sql app '@/work/tests/run.sql' /work/tests | tee artifacts/ut-results.txt
            grep -Eq '[1-9][0-9]* tests, 0 failed, 0 errored, 0 disabled' artifacts/ut-results.txt ;;
        test-client) dotnet test client/RewardOps.sln --filter 'Service!=ORDS' --logger trx --results-directory artifacts ;;
        test) run test-db; run test-client ;;
        perf) mkdir -p artifacts; sql app '@/work/perf/run.sql' | tee artifacts/plans.txt ;;
        ords) source scripts/ords.sh ;;
        cli) shift; dotnet run --project client/RewardOps.Cli -- "$@" ;;
        *) echo "Unknown command $1" >&2; exit 2 ;;
    esac
}
run "$@"
