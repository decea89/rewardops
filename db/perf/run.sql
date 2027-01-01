SET LINESIZE 200 PAGESIZE 500 TRIMSPOOL ON FEEDBACK OFF
SELECT banner_full FROM v$version;
PROMPT PLAN 1
SELECT /*+ gather_plan_statistics */ SUM(amount) FROM (
    SELECT amount FROM ro_grant WHERE currency = 'GOLD' AND player_id = 42
    UNION ALL
    SELECT -amount FROM ro_spend WHERE currency = 'GOLD' AND player_id = 42
);
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
PROMPT PLAN 2
SELECT /*+ gather_plan_statistics */ balance FROM ro_wallet WHERE player_id = 42 AND currency = 'GOLD';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
PROMPT PLAN 3
SELECT /*+ gather_plan_statistics */ p.player_id, NVL(w.balance, 0) score FROM ro_player p
LEFT JOIN (
    SELECT player_id, SUM(amount) balance FROM (
        SELECT player_id, amount FROM ro_grant WHERE currency = 'GOLD'
        UNION ALL
        SELECT player_id, -amount FROM ro_spend WHERE currency = 'GOLD'
    ) GROUP BY player_id
) w ON w.player_id = p.player_id
WHERE p.region = 'ES' AND p.status = 'ACTIVE'
ORDER BY score DESC, p.player_id FETCH FIRST 10 ROWS ONLY;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
PROMPT PLAN 4
SELECT /*+ gather_plan_statistics */ p.player_id, NVL(w.balance, 0) score FROM ro_player p
LEFT JOIN (
    SELECT player_id, balance FROM ro_wallet WHERE currency = 'GOLD'
) w ON w.player_id = p.player_id
WHERE p.region = 'ES' AND p.status = 'ACTIVE'
ORDER BY score DESC, p.player_id FETCH FIRST 10 ROWS ONLY;
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
PROMPT PLAN 5
SELECT /*+ gather_plan_statistics FULL(g) */ COUNT(*) FROM ro_grant g
WHERE granted_at >= TIMESTAMP '2025-03-01 00:00:00' AND granted_at < TIMESTAMP '2025-03-02 00:00:00';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
PROMPT PLAN 6
SELECT /*+ gather_plan_statistics */ COUNT(*) FROM ro_grant g
WHERE granted_at >= TIMESTAMP '2025-03-01 00:00:00' AND granted_at < TIMESTAMP '2025-03-02 00:00:00';
SELECT * FROM TABLE(DBMS_XPLAN.DISPLAY_CURSOR(NULL, NULL, 'ALLSTATS LAST'));
