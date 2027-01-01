WHENEVER SQLERROR EXIT FAILURE ROLLBACK
BEGIN
    INSERT INTO ro_region
    SELECT COLUMN_VALUE, COLUMN_VALUE FROM TABLE(sys.odcivarchar2list('ES','PT','FR','DE','UK','US','IT','JP','CA','BR'));
    INSERT INTO ro_currency VALUES ('GOLD','Gold',1000000);
    INSERT INTO ro_currency VALUES ('GEMS','Gems',100000);
    INSERT INTO ro_player(alias, region, created_at)
    SELECT 'Player' || LPAD(LEVEL, 4, '0'),
        SUBSTR('ESPTFRDEUKUSITJPCABR', 1 + 2 * MOD(LEVEL-1, 10), 2), TIMESTAMP '2024-01-01 00:00:00'
    FROM dual CONNECT BY LEVEL <= 5000;
    INSERT INTO ro_reward_event
    SELECT 'SEASON_' || LEVEL, 'Season ' || LEVEL,
        CASE WHEN MOD(LEVEL, 5) = 0 THEN 'GEMS' ELSE 'GOLD' END, 50,
        TIMESTAMP '2024-01-01 00:00:00', TIMESTAMP '2035-01-01 00:00:00', 'Y'
    FROM dual CONNECT BY LEVEL <= 20;
    INSERT INTO ro_reward_event VALUES ('WELCOME','Welcome bonus','GOLD',100,
        TIMESTAMP '2024-01-01 00:00:00', TIMESTAMP '2035-01-01 00:00:00','Y');
    INSERT INTO ro_grant(player_id, event_key, currency, amount, granted_at)
    SELECT p.player_id, e.event_key, e.currency, 1 + MOD(p.player_id * 37 + n * 17, 100),
        TIMESTAMP '2025-01-01 00:00:00' + NUMTODSINTERVAL(MOD((p.player_id-1)*20+n,365), 'DAY')
    FROM ro_player p CROSS JOIN (SELECT LEVEL n FROM dual CONNECT BY LEVEL <= 20) s
    JOIN ro_reward_event e ON e.event_key = 'SEASON_' || s.n;
    INSERT INTO ro_wallet SELECT player_id, currency, SUM(amount), COUNT(*)
    FROM ro_grant GROUP BY player_id, currency;
    COMMIT;
    DBMS_STATS.GATHER_SCHEMA_STATS(USER, cascade => TRUE);
END;
/
SELECT (SELECT COUNT(*) FROM ro_player) players, (SELECT COUNT(*) FROM ro_grant) grants_total,
    (SELECT COUNT(*) FROM ro_reconciliation_v) discrepancies FROM dual;
