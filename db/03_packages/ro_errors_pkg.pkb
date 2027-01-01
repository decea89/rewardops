CREATE OR REPLACE PACKAGE BODY ro_errors_pkg AS
    PROCEDURE raise_error(p_code PLS_INTEGER) IS
    BEGIN
        RAISE_APPLICATION_ERROR(p_code, CASE p_code
            WHEN c_invalid THEN 'Invalid input'
            WHEN c_conflict THEN 'Conflicting reward or request'
            WHEN c_player THEN 'Player is not active'
            WHEN c_event THEN 'Event is not available'
            WHEN c_funds THEN 'Insufficient funds'
            WHEN c_limit THEN 'Balance limit exceeded'
            WHEN c_missing THEN 'Unknown player, region or currency'
            ELSE 'Unexpected application error' END);
    END;
END ro_errors_pkg;
/
