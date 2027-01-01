# Two purchases, one wallet

Run `make test-client` after setup. [SecondSpendWaitsThenSeesCommittedBalance](../client/RewardOps.Tests/IntegrationTests.cs) uses two physical Oracle sessions and a fresh player.

| Stage | Session A | Session B |
| --- | --- | --- |
| Setup | Credit 100 GOLD and commit | |
| First debit | Lock the wallet with SELECT FOR UPDATE, debit 80, hold the transaction | |
| Contention | Query V$SESSION for a waiter blocked by A | Attempt a debit of 80, wait on the wallet |
| Release | Commit the first debit | Read the remaining 20 and reject the debit with -20005 |
| Verify | Read 20 GOLD and zero reconciliation differences | |

This sequence passed against Oracle Free 26ai. The test allows 15 seconds to observe the TX row lock wait and fails if the second operation finishes early. A separate test submits two concurrent retries and checks that the credited amount appears only once.

A spend checks player eligibility after acquiring the wallet. A concurrent status change after that check can overlap an already authorized purchase. Grants and campaigns lock players before touching wallets. Callers should keep transactions short and avoid holding a wallet lock while requesting an unrelated player lock.
