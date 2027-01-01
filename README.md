# RewardOps

An Oracle PL/SQL back office for game rewards. Grant a season bonus once, spend it safely from competing sessions and reconcile every wallet against its ledger.

[![Manual CI](https://img.shields.io/badge/CI-manual-486581)](https://github.com/decea89/rewardops/actions/workflows/ci.yml)
[![Local checks](https://img.shields.io/badge/local%20checks-54%20passed-217346)](docs/validation.md)
![Oracle](https://img.shields.io/badge/Oracle-Free-C74634)
![PL/SQL](https://img.shields.io/badge/PL%2FSQL-19c%20target-414141)
![.NET](https://img.shields.io/badge/.NET-10-512BD4)
[![License](https://img.shields.io/badge/license-MIT-215A44)](LICENSE)

## Engineering highlights

* **Correctness** · Foreign keys and unique constraints enforce the ledger model. PL/SQL packages implement idempotency, domain errors, savepoints, row locking and autonomous auditing.
* **Campaigns** · BULK COLLECT and FORALL SAVE EXCEPTIONS isolate duplicate grants and retain a per-player error report.
* **Reporting** · Analytic SQL ranks tied players. A maintained wallet reduced logical reads for a regional top ten from **598 to 67** on the [local fixture](docs/performance.md).
* **Integration** · ORDS with OAuth 2.0, a typed HTTP client and a direct ODP.NET CLI. A Docker lab runs utPLSQL and xUnit against Oracle Free.

```mermaid
flowchart LR
    CLI[".NET CLI"] --> Data["ODP.NET"]
    Data --> PL["PL/SQL packages"]
    HTTP["Typed HttpClient"] --> ORDS["ORDS + OAuth"]
    ORDS --> PL
    APEX["APEX guide"] -.-> PL
    PL --> DB[("Ledger, wallets and audit")]
    DB --> Views["Rankings and reconciliation"]
    Views --> ORDS
```

[Architecture and schema](docs/architecture.md) · [Locking test](docs/concurrency.md) · [Design decisions](docs/decisions.md) · [Error codes](docs/error-codes.md) · [APEX build guide](apex/README.md)

## Quick start

From a fresh checkout, use Bash, GNU Make, Docker Compose v2 with Linux containers, curl, sha256sum and the .NET 10 SDK. Reserve port 1521. The first run downloads Oracle Free and utPLSQL. Use the example passwords only on an isolated local machine.

```bash
cp .env.example .env
docker compose up -d --wait db
make install seed test
bash scripts/run.sh cli balance 1 GOLD
bash scripts/run.sh cli leaderboard ES GOLD
```

The seed loads 5,000 players and 100,000 grants. Run it once per empty schema. Integration tests add synthetic players. Run `make perf` before tests for a pristine benchmark. `make install` refreshes packages without clearing data. **`make uninstall` removes the application tables and their data** in the dedicated lab schema. `make down` retains the Docker volume.

## One credit, two requests

Observed on the seeded database. Player 1 starts with 828 GOLD. Replaying a credit leaves the balance at 928. Changing the amount returns exit code 1.

```console
$ bash scripts/run.sh cli award 1 WELCOME 100
Award accepted
$ bash scripts/run.sh cli award 1 WELCOME 100
Award accepted
$ bash scripts/run.sh cli award 1 WELCOME 101
ORA-20002: Conflicting reward or request
$ bash scripts/run.sh cli balance 1 GOLD
928
$ bash scripts/run.sh cli spend 1 GOLD 10 shop
Spend accepted
```

## Validation

[Local test output](docs/validation.md) includes the reload check, HTTP responses and .NET results. The GitHub Actions workflow is manual. An account restriction prevented the hosted run from starting.

| Component | Local result | Workflow coverage |
| --- | --- | --- |
| Oracle Free 26ai | Install, reinstall, seed, zero discrepancies, 38 utPLSQL tests passed | Database job, including uninstall and reload |
| SQL tuning | Six real plans captured | Buffer counts in the job summary |
| .NET 10 | Five Oracle integration tests passed, including a measured lock wait | .NET job |
| ORDS 26.3 | Ten HTTP checks and one typed client test passed | .NET job with optional Compose profile |
| Oracle 19c | Compatibility target, untested | No 19c instance |
| APEX | Manual build guide, untested | No workspace or export |

For the [REST demo](db/ords/module.sql), install Python 3 and reserve port 8181. Run `make ords` for the HTTP checks or `REWARDOPS_TEST_HTTP=http://127.0.0.1:8181/ords/rewardops/v1/ make ords` to include the typed client. Each run rotates the local smoke client, obtains a bearer token in memory and creates a test player. All routes require authentication. The local profile uses HTTP on loopback. Use TLS and independent credentials in any shared environment.

## About the author

Built by Fernando de Cea — Senior Software Engineer (C#/.NET, Unity, Oracle PL/SQL). Oracle PL/SQL Developer Associate.

[Portfolio](https://deceadev.com) · [LinkedIn](https://www.linkedin.com/in/fernandodecea/)
