CREATE OR REPLACE PACKAGE ro_report_pkg AS
    FUNCTION leaderboard(p_region VARCHAR2, p_currency VARCHAR2) RETURN SYS_REFCURSOR;
    FUNCTION running_totals(p_player_id NUMBER, p_currency VARCHAR2) RETURN SYS_REFCURSOR;
    FUNCTION top_earners(p_currency VARCHAR2, p_from TIMESTAMP, p_to TIMESTAMP) RETURN SYS_REFCURSOR;
END ro_report_pkg;
/
