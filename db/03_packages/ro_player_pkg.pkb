CREATE OR REPLACE PACKAGE BODY ro_player_pkg AS
    PROCEDURE create_player(p_alias VARCHAR2, p_region VARCHAR2, p_player_id OUT NUMBER) IS
        e_region EXCEPTION;
        PRAGMA EXCEPTION_INIT(e_region, -2291);
    BEGIN
        IF TRIM(p_alias) IS NULL OR LENGTHB(TRIM(p_alias)) > 40 OR p_region IS NULL THEN
            ro_errors_pkg.raise_error(ro_errors_pkg.c_invalid);
        END IF;
        INSERT INTO ro_player(alias, region) VALUES (TRIM(p_alias), p_region)
        RETURNING player_id INTO p_player_id;
    EXCEPTION
        WHEN DUP_VAL_ON_INDEX OR e_region THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_invalid);
    END;

    PROCEDURE ban(p_player_id NUMBER) IS
    BEGIN
        UPDATE ro_player SET status = 'BANNED' WHERE player_id = p_player_id AND status = 'ACTIVE';
        IF SQL%ROWCOUNT = 0 THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_player); END IF;
    END;

    PROCEDURE soft_delete(p_player_id NUMBER) IS
    BEGIN
        UPDATE ro_player SET status = 'DELETED' WHERE player_id = p_player_id AND status <> 'DELETED';
        IF SQL%ROWCOUNT = 0 THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_player); END IF;
    END;

    FUNCTION get_by_alias(p_alias VARCHAR2) RETURN ro_player%ROWTYPE IS
        l_player ro_player%ROWTYPE;
    BEGIN
        SELECT * INTO l_player FROM ro_player WHERE alias = TRIM(p_alias);
        RETURN l_player;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_missing);
    END;
END ro_player_pkg;
/
