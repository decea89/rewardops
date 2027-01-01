CREATE OR REPLACE PACKAGE BODY ro_report_pkg AS
    FUNCTION leaderboard(p_region VARCHAR2, p_currency VARCHAR2) RETURN SYS_REFCURSOR IS
        l_rows SYS_REFCURSOR;
    BEGIN
        OPEN l_rows FOR SELECT * FROM ro_leaderboard_v
        WHERE region = p_region AND currency = p_currency ORDER BY row_no;
        RETURN l_rows;
    END;

    FUNCTION running_totals(p_player_id NUMBER, p_currency VARCHAR2) RETURN SYS_REFCURSOR IS
        l_rows SYS_REFCURSOR;
    BEGIN
        OPEN l_rows FOR
        SELECT at_time, delta, SUM(delta) OVER (ORDER BY at_time, kind, id ROWS UNBOUNDED PRECEDING) balance
        FROM (
            SELECT granted_at at_time, amount delta, 1 kind, grant_id id FROM ro_grant
            WHERE player_id = p_player_id AND currency = p_currency
            UNION ALL
            SELECT spent_at, -amount, 2, spend_id FROM ro_spend
            WHERE player_id = p_player_id AND currency = p_currency
        ) ORDER BY at_time, kind, id;
        RETURN l_rows;
    END;

    FUNCTION top_earners(p_currency VARCHAR2, p_from TIMESTAMP, p_to TIMESTAMP) RETURN SYS_REFCURSOR IS
        l_rows SYS_REFCURSOR;
    BEGIN
        OPEN l_rows FOR SELECT player_id, SUM(amount) earned FROM ro_grant
        WHERE currency = p_currency AND granted_at >= p_from AND granted_at < p_to
        GROUP BY player_id ORDER BY earned DESC, player_id FETCH FIRST 10 ROWS ONLY;
        RETURN l_rows;
    END;
END ro_report_pkg;
/
