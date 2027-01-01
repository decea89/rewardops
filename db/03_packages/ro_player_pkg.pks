CREATE OR REPLACE PACKAGE ro_player_pkg AS
    PROCEDURE create_player(p_alias VARCHAR2, p_region VARCHAR2, p_player_id OUT NUMBER);
    PROCEDURE ban(p_player_id NUMBER);
    PROCEDURE soft_delete(p_player_id NUMBER);
    FUNCTION get_by_alias(p_alias VARCHAR2) RETURN ro_player%ROWTYPE;
END ro_player_pkg;
/
