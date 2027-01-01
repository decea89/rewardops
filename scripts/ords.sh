# Sourced by run.sh to share the SQL*Plus connection and environment.
docker compose --profile ords up -d --build ords
base=http://127.0.0.1:8181/ords/rewardops
for i in {1..120}; do
    if curl -s -o /dev/null "$base/"; then break; fi
    sleep 2
done
sql app '@/work/ords/module.sql'
credentials=$(sql app '@/work/ords/client.sql' | tr -d '\r\n')
token=$(curl -fsS -u "$credentials" -d grant_type=client_credentials "$base/oauth/token" |
    python3 -c 'import json,sys; print(json.load(sys.stdin)["access_token"])')
unset credentials
player=$(sql app "SET HEADING OFF FEEDBACK OFF SERVEROUTPUT ON
DECLARE
    l_id NUMBER;
BEGIN
    ro_player_pkg.create_player('API_' || RAWTOHEX(SYS_GUID()), 'ES', l_id);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(l_id);
END;
/" | tr -d '[:space:]')
[[ "$player" =~ ^[0-9]+$ ]]
response=$(mktemp)
trap 'rm -f "$response"' EXIT
auth=(-H "Authorization: Bearer $token")
check() {
    local expected=$1 path=$2 status
    shift 2
    status=$(curl -sS -o "$response" -w '%{http_code}' "$base/v1/$path" "$@")
    echo "$path $status"
    [[ $status == "$expected" ]]
}
post() {
    check "$1" grants "${auth[@]}" -H 'Content-Type: application/json' \
        -d "{\"player_id\":$player,\"event_key\":\"$2\",\"amount\":$3}"
}
check 401 grants -H 'Content-Type: application/json' -d '{}'
check 401 "players/$player/balance"
check 200 "players/$player/balance" "${auth[@]}"
post 201 WELCOME 100
post 200 WELCOME 100
post 409 WELCOME 200
post 400 SEASON_1 -5
post 400 MISSING 5
check 200 "players/$player/balance" "${auth[@]}"
python3 -c 'import json,sys; assert {x["currency"]:x["balance_amount"] for x in json.load(sys.stdin)["items"]} == {"GOLD":100,"GEMS":0}' < "$response"
check 200 leaderboard/ES "${auth[@]}"
python3 -c 'import json,sys; a=json.load(sys.stdin)["items"]; assert len(a)==10 and a[0]["rank_no"]==1' < "$response"
echo '10 ORDS checks passed'
if [[ -n "${REWARDOPS_TEST_HTTP:-}" ]]; then
    export REWARDOPS_TOKEN="$token"
    dotnet test client/RewardOps.sln --filter FullyQualifiedName~LiveApi
fi
