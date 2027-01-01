# Transaction boundaries

```mermaid
erDiagram
    RO_REGION ||--o{ RO_PLAYER : groups
    RO_REGION ||--o{ RO_BATCH_RUN : targets
    RO_PLAYER ||--o{ RO_WALLET : owns
    RO_CURRENCY ||--o{ RO_WALLET : denominates
    RO_CURRENCY ||--o{ RO_REWARD_EVENT : defines
    RO_REWARD_EVENT ||--o{ RO_GRANT : funds
    RO_PLAYER ||--o{ RO_GRANT : receives
    RO_PLAYER ||--o{ RO_SPEND : makes
    RO_CURRENCY ||--o{ RO_SPEND : denominates
    RO_REWARD_EVENT ||--o{ RO_BATCH_RUN : initiates
    RO_BATCH_RUN ||--o{ RO_BATCH_ERROR : records
    RO_PLAYER ||--o{ RO_BATCH_ERROR : references
    RO_AUDIT_LOG {
        number audit_id PK
        varchar2 entity
        number entity_id
        clob payload
    }
```

A grant references the event and currency together. A wallet is keyed by player and currency. Missing wallets display as zero. The reconciliation view compares signed ledger totals and movement counts to the stored balance and version, including missing rows on either side.

```mermaid
sequenceDiagram
    participant App as APEX / ORDS / .NET
    participant P as ro_rewards_pkg
    participant DB as Oracle
    App->>P: award(player, event, amount, request)
    P->>DB: Lock player and check prior grant
    alt Same credit
        P-->>App: Accept retry
    else New credit
        P->>DB: Insert grant and merge wallet
        P->>DB: Commit autonomous audit entry
        P-->>App: Return with transaction open
    else Conflict
        P->>DB: Roll back to package savepoint
        P-->>App: ORA-20002
    end
    App->>DB: Commit or roll back
```

ORDS and the direct .NET client own their transaction boundaries. The ORDS handler locks the player before checking existence so concurrent requests can distinguish creation from replay. The API exposes balances, GOLD rankings and grants. Spending is available through PL/SQL and the direct CLI. APEX uses the parsing schema and calls the same packages.
