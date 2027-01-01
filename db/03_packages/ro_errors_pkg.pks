CREATE OR REPLACE PACKAGE ro_errors_pkg AS
    c_invalid CONSTANT PLS_INTEGER := -20001;
    c_conflict CONSTANT PLS_INTEGER := -20002;
    c_player CONSTANT PLS_INTEGER := -20003;
    c_event CONSTANT PLS_INTEGER := -20004;
    c_funds CONSTANT PLS_INTEGER := -20005;
    c_limit CONSTANT PLS_INTEGER := -20006;
    c_missing CONSTANT PLS_INTEGER := -20007;
    PROCEDURE raise_error(p_code PLS_INTEGER);
END ro_errors_pkg;
/
