# What does a wallet save?

Oracle AI Database 26ai Free 23.26.4.0.0, gvenzl/oracle-free:slim, Ubuntu 24.04 guest, 4 vCPUs, 8 GiB. One local run after gathering schema statistics, with 5,000 players, 100,000 grants, 10,000 wallets and no spends. Run `make perf` immediately after seeding. The six [queries](../db/perf/run.sql) collect row-source statistics. Compare **Buffers** at operation 0, not elapsed times on a warm VM.

| Query | Baseline | Alternative | Logical reads |
| --- | --- | --- | ---: |
| Player 42, GOLD | Add credits and debits | Wallet primary key | 22 â†’ 3 |
| ES top ten, GOLD | Aggregate ledger and join | Join current wallets | 598 â†’ 67 |
| Grants on 1 March 2025 | Forced full scan | Time index | 568 â†’ 3 |

* The player/event constraint index finds exactly the 20 estimated grants. Reading their amounts requires table visits. The wallet needs a single primary-key lookup, one row estimated and returned. Both return 900.
* The ledger plan estimates 50,000 GOLD grants and reads 80,000. The fixture has four GOLD events per GEMS event. The wallet scan estimates and returns 5,000 GOLD balances. Maintaining this projection adds a write and a lock to every movement.
* Both date plans estimate 549 rows and find 274. The baseline uses a FULL hint to leave the index in place. The range scan can answer COUNT(*) from the index alone. Fetching grant details would add table visits.

The rankings use a player-ID tie break. The half-open day range avoids applying a function to the indexed timestamp. These figures describe this fixture and optimizer, with no production throughput claim.

## Captured DBMS_XPLAN output

```text
BANNER_FULL
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
Oracle AI Database 26ai Free Release 23.26.4.0.0 - Develop, Learn, and Run for Free
Version 23.26.4.0.0

PLAN 1

SUM(AMOUNT)
-----------
	900

PLAN_TABLE_OUTPUT
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SQL_ID	6sqgvup3mh1ca, child number 0
-------------------------------------
SELECT /*+ gather_plan_statistics */ SUM(amount) FROM (     SELECT
amount FROM ro_grant WHERE currency = 'GOLD' AND player_id = 42
UNION ALL     SELECT -amount FROM ro_spend WHERE currency = 'GOLD' AND
player_id = 42 )

Plan hash value: 800627461

-----------------------------------------------------------------------------------------------------------------------
| Id  | Operation			       | Name		    | Starts | E-Rows | A-Rows |   A-Time   | Buffers |
-----------------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT		       |		    |	   1 |	      |      1 |00:00:00.01 |	   22 |
|   1 |  SORT AGGREGATE 		       |		    |	   1 |	    1 |      1 |00:00:00.01 |	   22 |
|   2 |   VIEW				       |		    |	   1 |	   11 |     16 |00:00:00.01 |	   22 |
|   3 |    UNION-ALL			       |		    |	   1 |	   11 |     16 |00:00:00.01 |	   22 |
|*  4 |     TABLE ACCESS BY INDEX ROWID BATCHED| RO_GRANT	    |	   1 |	   10 |     16 |00:00:00.01 |	   22 |
|*  5 |      INDEX RANGE SCAN		       | RO_ONCE	    |	   1 |	   20 |     20 |00:00:00.01 |	    2 |
|*  6 |     TABLE ACCESS BY INDEX ROWID BATCHED| RO_SPEND	    |	   1 |	    1 |      0 |00:00:00.01 |	    0 |
|*  7 |      INDEX RANGE SCAN		       | RO_SPEND_PLAYER_IX |	   0 |	    1 |      0 |00:00:00.01 |	    0 |
-----------------------------------------------------------------------------------------------------------------------

Predicate Information (identified by operation id):
---------------------------------------------------

   4 - filter(("CURRENCY"='GOLD' AND TRUNC("AMOUNT")>0))
   5 - access("PLAYER_ID"=42)
   6 - filter(TRUNC("AMOUNT")>0)
   7 - access("PLAYER_ID"=42 AND "CURRENCY"='GOLD')

PLAN 2

   BALANCE
----------
       900

PLAN_TABLE_OUTPUT
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SQL_ID	3u78qy0axs0t8, child number 0
-------------------------------------
SELECT /*+ gather_plan_statistics */ balance FROM ro_wallet WHERE
player_id = 42 AND currency = 'GOLD'

Plan hash value: 2944645240

-----------------------------------------------------------------------------------------------------
| Id  | Operation		    | Name	  | Starts | E-Rows | A-Rows |	 A-Time   | Buffers |
-----------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT	    |		  |	 1 |	    |	   1 |00:00:00.01 |	  3 |
|*  1 |  TABLE ACCESS BY INDEX ROWID| RO_WALLET   |	 1 |	  1 |	   1 |00:00:00.01 |	  3 |
|*  2 |   INDEX UNIQUE SCAN	    | SYS_C009283 |	 1 |	  1 |	   1 |00:00:00.01 |	  2 |
-----------------------------------------------------------------------------------------------------

Predicate Information (identified by operation id):
---------------------------------------------------

   1 - filter(TRUNC("BALANCE")>=0)
   2 - access("PLAYER_ID"=42 AND "CURRENCY"='GOLD')

PLAN 3

 PLAYER_ID	SCORE
---------- ----------
	61	  948
       161	  948
       261	  948
       361	  948
       461	  948
       561	  948
       661	  948
       761	  948
       861	  948
       961	  948

PLAN_TABLE_OUTPUT
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SQL_ID	fszs0dy1gnur8, child number 0
-------------------------------------
SELECT /*+ gather_plan_statistics */ p.player_id, NVL(w.balance, 0)
score FROM ro_player p LEFT JOIN (     SELECT player_id, SUM(amount)
balance FROM (	       SELECT player_id, amount FROM ro_grant WHERE
currency = 'GOLD'	  UNION ALL	    SELECT player_id, -amount
FROM ro_spend WHERE currency = 'GOLD'	  ) GROUP BY player_id ) w ON
w.player_id = p.player_id WHERE p.region = 'ES' AND p.status = 'ACTIVE'
ORDER BY score DESC, p.player_id FETCH FIRST 10 ROWS ONLY

Plan hash value: 618568878

--------------------------------------------------------------------------------------------------------------------------------------------------------
| Id  | Operation				   | Name		  | Starts | E-Rows | A-Rows |	 A-Time   | Buffers |  OMem |  1Mem | Used-Mem |
--------------------------------------------------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT			   |			  |	 1 |	    |	  10 |00:00:00.02 |	598 |	    |	    |	       |
|*  1 |  COUNT STOPKEY				   |			  |	 1 |	    |	  10 |00:00:00.02 |	598 |	    |	    |	       |
|   2 |   VIEW					   |			  |	 1 |   4999 |	  10 |00:00:00.02 |	598 |	    |	    |	       |
|*  3 |    SORT ORDER BY STOPKEY		   |			  |	 1 |   4999 |	  10 |00:00:00.02 |	598 |  2048 |  2048 | 2048  (0)|
|   4 |     HASH GROUP BY			   |			  |	 1 |   4999 |	 500 |00:00:00.02 |	598 |  1028K|  1028K| 1571K (0)|
|*  5 |      HASH JOIN OUTER			   |			  |	 1 |   4999 |	8000 |00:00:00.02 |	598 |  1610K|  1610K| 1515K (0)|
|*  6 |       TABLE ACCESS FULL 		   | RO_PLAYER		  |	 1 |	500 |	 500 |00:00:00.01 |	 30 |	    |	    |	       |
|   7 |       VIEW				   |			  |	 1 |  50001 |  80000 |00:00:00.03 |	568 |	    |	    |	       |
|   8 |        UNION-ALL			   |			  |	 1 |  50001 |  80000 |00:00:00.02 |	568 |	    |	    |	       |
|*  9 | 	TABLE ACCESS FULL		   | RO_GRANT		  |	 1 |  50000 |  80000 |00:00:00.01 |	568 |	    |	    |	       |
|* 10 | 	TABLE ACCESS BY INDEX ROWID BATCHED| RO_SPEND		  |	 1 |	  1 |	   0 |00:00:00.01 |	  0 |	    |	    |	       |
|* 11 | 	 INDEX RANGE SCAN		   | RO_SPEND_CURRENCY_IX |	 0 |	  1 |	   0 |00:00:00.01 |	  0 |	    |	    |	       |
--------------------------------------------------------------------------------------------------------------------------------------------------------

Predicate Information (identified by operation id):
---------------------------------------------------

   1 - filter(ROWNUM<=10)
   3 - filter(ROWNUM<=10)
   5 - access("PLAYER_ID"="P"."PLAYER_ID")
   6 - filter(("P"."REGION"='ES' AND "P"."STATUS"='ACTIVE'))
   9 - filter(("CURRENCY"='GOLD' AND TRUNC("AMOUNT")>0))
  10 - filter(TRUNC("AMOUNT")>0)
  11 - access("CURRENCY"='GOLD')

PLAN 4

 PLAYER_ID	SCORE
---------- ----------
	61	  948
       161	  948
       261	  948
       361	  948
       461	  948
       561	  948
       661	  948
       761	  948
       861	  948
       961	  948

PLAN_TABLE_OUTPUT
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SQL_ID	4vt4phskhvb20, child number 0
-------------------------------------
SELECT /*+ gather_plan_statistics */ p.player_id, NVL(w.balance, 0)
score FROM ro_player p LEFT JOIN (     SELECT player_id, balance FROM
ro_wallet WHERE currency = 'GOLD' ) w ON w.player_id = p.player_id
WHERE p.region = 'ES' AND p.status = 'ACTIVE' ORDER BY score DESC,
p.player_id FETCH FIRST 10 ROWS ONLY

Plan hash value: 1360633046

--------------------------------------------------------------------------------------------------------------------------
| Id  | Operation		| Name	    | Starts | E-Rows | A-Rows |   A-Time   | Buffers |  OMem |  1Mem | Used-Mem |
--------------------------------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT	|	    |	   1 |	      |     10 |00:00:00.01 |	   67 |       |       | 	 |
|*  1 |  COUNT STOPKEY		|	    |	   1 |	      |     10 |00:00:00.01 |	   67 |       |       | 	 |
|   2 |   VIEW			|	    |	   1 |	  667 |     10 |00:00:00.01 |	   67 |       |       | 	 |
|*  3 |    SORT ORDER BY STOPKEY|	    |	   1 |	  667 |     10 |00:00:00.01 |	   67 |  2048 |  2048 | 2048  (0)|
|*  4 |     HASH JOIN OUTER	|	    |	   1 |	  667 |    500 |00:00:00.01 |	   67 |  2546K|  2546K| 1562K (0)|
|*  5 |      TABLE ACCESS FULL	| RO_PLAYER |	   1 |	  500 |    500 |00:00:00.01 |	   30 |       |       | 	 |
|*  6 |      TABLE ACCESS FULL	| RO_WALLET |	   1 |	 5000 |   5000 |00:00:00.01 |	   37 |       |       | 	 |
--------------------------------------------------------------------------------------------------------------------------

Predicate Information (identified by operation id):
---------------------------------------------------

   1 - filter(ROWNUM<=10)
   3 - filter(ROWNUM<=10)
   4 - access("PLAYER_ID"="P"."PLAYER_ID")
   5 - filter(("P"."REGION"='ES' AND "P"."STATUS"='ACTIVE'))
   6 - filter("CURRENCY"='GOLD')

PLAN 5

  COUNT(*)
----------
       274

PLAN_TABLE_OUTPUT
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SQL_ID	5kj6ctv09d6zx, child number 0
-------------------------------------
SELECT /*+ gather_plan_statistics FULL(g) */ COUNT(*) FROM ro_grant g
WHERE granted_at >= TIMESTAMP '2025-03-01 00:00:00' AND granted_at <
TIMESTAMP '2025-03-02 00:00:00'

Plan hash value: 3137275831

-----------------------------------------------------------------------------------------
| Id  | Operation	   | Name     | Starts | E-Rows | A-Rows |   A-Time   | Buffers |
-----------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT   |	      |      1 |	|      1 |00:00:00.01 |     568 |
|   1 |  SORT AGGREGATE    |	      |      1 |      1 |      1 |00:00:00.01 |     568 |
|*  2 |   TABLE ACCESS FULL| RO_GRANT |      1 |    549 |    274 |00:00:00.01 |     568 |
-----------------------------------------------------------------------------------------

Predicate Information (identified by operation id):
---------------------------------------------------

   2 - filter(("GRANTED_AT"<TIMESTAMP' 2025-03-02 00:00:00.000000000' AND
	      "GRANTED_AT">=TIMESTAMP' 2025-03-01 00:00:00.000000000'))

PLAN 6

  COUNT(*)
----------
       274

PLAN_TABLE_OUTPUT
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
SQL_ID	3p78469va8gbw, child number 0
-------------------------------------
SELECT /*+ gather_plan_statistics */ COUNT(*) FROM ro_grant g WHERE
granted_at >= TIMESTAMP '2025-03-01 00:00:00' AND granted_at <
TIMESTAMP '2025-03-02 00:00:00'

Plan hash value: 4039241983

------------------------------------------------------------------------------------------------
| Id  | Operation	  | Name	     | Starts | E-Rows | A-Rows |   A-Time   | Buffers |
------------------------------------------------------------------------------------------------
|   0 | SELECT STATEMENT  |		     |	    1 |        |      1 |00:00:00.01 |	     3 |
|   1 |  SORT AGGREGATE   |		     |	    1 |      1 |      1 |00:00:00.01 |	     3 |
|*  2 |   INDEX RANGE SCAN| RO_GRANT_TIME_IX |	    1 |    549 |    274 |00:00:00.01 |	     3 |
------------------------------------------------------------------------------------------------

Predicate Information (identified by operation id):
---------------------------------------------------

   2 - access("GRANTED_AT">=TIMESTAMP' 2025-03-01 00:00:00.000000000' AND
	      "GRANTED_AT"<TIMESTAMP' 2025-03-02 00:00:00.000000000')
```
