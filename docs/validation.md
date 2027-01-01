# Local integration results

1 January 2027 · Ubuntu 24.04.5 · Docker Compose · Oracle Free 23.26.4 · utPLSQL 3.2.4 · ORDS 26.3.2 · .NET SDK 10.0.405

The local run exercised the database and .NET commands in the [manual workflow](../.github/workflows/ci.yml). GitHub Actions did not start its jobs because of an account restriction. These results come from the local Linux VM.

## Reproduce

On an empty instance after `make up`, use the commands below. The uninstall step **deletes RewardOps data**. Use a disposable lab database.

```bash
make install seed
make install test-db perf
make uninstall install seed test-db
make test-client
REWARDOPS_TEST_HTTP=http://127.0.0.1:8181/ords/rewardops/v1/ make ords
```

## Selected output

The three numeric columns show player count, grant count and reconciliation differences. The database suite runs twice to cover installation over existing data and a fresh reload. The first xUnit run covers Oracle. The last covers the typed HTTP client. A final query of ro_reconciliation_v returned zero discrepancies.

```text
      5000	 100000 	    0
38 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)
      5000	 100000 	    0
38 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)
Passed!  - Failed:     0, Passed:     5, Skipped:     0, Total:     5, Duration: 1 s - RewardOps.Tests.dll (net10.0)
grants 401
players/5007/balance 401
players/5007/balance 200
grants 201
grants 200
grants 409
grants 400
grants 400
players/5007/balance 200
leaderboard/ES 200
10 ORDS checks passed
Passed!  - Failed:     0, Passed:     1, Skipped:     0, Total:     1, Duration: 1 s - RewardOps.Tests.dll (net10.0)
```

## utPLSQL after reload

```text
Reward economy
zero award [.016 sec]
negative award [.012 sec]
fraction award [.01 sec]
blank event [.012 sec]
long event [.012 sec]
blank request [.011 sec]
missing player [.012 sec]
unknown event [.015 sec]
disabled event [.015 sec]
expired event [.013 sec]
future event [.013 sec]
banned award [.15 sec]
deleted award [.013 sec]
banned spend [.019 sec]
cap [.018 sec]
different amount [.011 sec]
request collision [.013 sec]
changed request [.013 sec]
zero spend [.011 sec]
negative spend [.011 sec]
fraction spend [.01 sec]
null spend [.009 sec]
blank reason [.012 sec]
unknown currency [.013 sec]
overspend [.012 sec]
invalid campaign [.015 sec]
bad alias [.013 sec]
duplicate alias [.014 sec]
unknown alias [.014 sec]
retry [.007 sec]
request retry [.006 sec]
spending [.015 sec]
empty wallet [.007 sec]
reconciles [.033 sec]
drift [.028 sec]
batch partial [.099 sec]
audit survives [.013 sec]
status audit [.006 sec]
Finished in .753525 seconds
38 tests, 0 failed, 0 errored, 0 disabled, 0 warning(s)
```

[Integration test code](../client/RewardOps.Tests/IntegrationTests.cs) · [HTTP assertions](../scripts/ords.sh) · [Six execution plans](performance.md)
