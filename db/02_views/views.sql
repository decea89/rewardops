CREATE OR REPLACE VIEW ro_balance_v AS
SELECT p.player_id, p.alias, p.region, p.status, c.code currency, NVL(w.balance, 0) balance
FROM ro_player p CROSS JOIN ro_currency c
LEFT JOIN ro_wallet w ON w.player_id = p.player_id AND w.currency = c.code;

CREATE OR REPLACE VIEW ro_leaderboard_v AS
SELECT b.*,
    ROW_NUMBER() OVER (PARTITION BY region, currency ORDER BY balance DESC, player_id) row_no,
    DENSE_RANK() OVER (PARTITION BY region, currency ORDER BY balance DESC) rank_no
FROM ro_balance_v b WHERE status = 'ACTIVE';

CREATE OR REPLACE VIEW ro_reconciliation_v AS
WITH movements AS (
    SELECT player_id, currency, amount delta FROM ro_grant
    UNION ALL
    SELECT player_id, currency, -amount FROM ro_spend
), ledger AS (
    SELECT player_id, currency, SUM(delta) total, COUNT(*) entries
    FROM movements GROUP BY player_id, currency
)
SELECT player_id, currency, w.balance, l.total ledger_balance, w.version, l.entries
FROM ro_wallet w FULL OUTER JOIN ledger l USING (player_id, currency)
WHERE NVL(w.balance, 0) <> NVL(l.total, 0) OR NVL(w.version, 0) <> NVL(l.entries, 0);
