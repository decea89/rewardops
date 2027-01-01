CREATE OR REPLACE PACKAGE BODY ro_rewards_pkg AS
    PROCEDURE audit_entry(p_action VARCHAR2, p_entity VARCHAR2, p_id NUMBER, p_payload VARCHAR2) IS
        PRAGMA AUTONOMOUS_TRANSACTION;
    BEGIN
        INSERT INTO ro_audit_log(who, action, entity, entity_id, payload)
        VALUES (COALESCE(SYS_CONTEXT('USERENV','CLIENT_IDENTIFIER'), USER), p_action, p_entity, p_id, p_payload);
        COMMIT;
    EXCEPTION
        WHEN OTHERS THEN ROLLBACK; RAISE;
    END;

    PROCEDURE lock_active(p_id NUMBER) IS
        l_status ro_player.status%TYPE;
    BEGIN
        -- Serialize grants with campaigns, status changes and first-wallet creation.
        SELECT status INTO l_status FROM ro_player WHERE player_id = p_id FOR UPDATE;
        IF l_status <> 'ACTIVE' THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_player); END IF;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_missing);
    END;

    PROCEDURE award(p_player_id NUMBER, p_event_key VARCHAR2, p_amount NUMBER DEFAULT NULL,
        p_request_id VARCHAR2 DEFAULT NULL) IS
        l_event ro_reward_event%ROWTYPE;
        l_existing ro_grant%ROWTYPE;
        l_amount NUMBER;
        l_limit NUMBER;
        l_id NUMBER;
        l_key VARCHAR2(32767) := TRIM(p_event_key);
    BEGIN
        SAVEPOINT ro_award_start;
        IF p_player_id IS NULL OR l_key IS NULL OR LENGTHB(l_key) > 40 OR
            p_amount <= 0 OR p_amount <> TRUNC(p_amount) OR LENGTHB(p_request_id) > 64 OR
            (p_request_id IS NOT NULL AND TRIM(p_request_id) IS NULL) THEN
            ro_errors_pkg.raise_error(ro_errors_pkg.c_invalid);
        END IF;
        lock_active(p_player_id);
        SELECT * INTO l_event FROM ro_reward_event WHERE event_key = l_key;
        l_amount := NVL(p_amount, l_event.default_amount);
        BEGIN
            SELECT * INTO l_existing FROM ro_grant WHERE player_id = p_player_id AND event_key = l_key;
            IF l_existing.amount <> l_amount OR (p_request_id IS NOT NULL AND
                (l_existing.request_id IS NULL OR p_request_id <> l_existing.request_id)) THEN
                ro_errors_pkg.raise_error(ro_errors_pkg.c_conflict);
            END IF;
            RETURN;
        EXCEPTION WHEN NO_DATA_FOUND THEN NULL;
        END;
        IF l_event.active <> 'Y' OR SYSTIMESTAMP < l_event.valid_from OR SYSTIMESTAMP >= l_event.valid_to THEN
            ro_errors_pkg.raise_error(ro_errors_pkg.c_event);
        END IF;
        SELECT max_balance INTO l_limit FROM ro_currency WHERE code = l_event.currency;
        INSERT INTO ro_grant(player_id, event_key, currency, amount, request_id)
        VALUES (p_player_id, l_key, l_event.currency, l_amount, p_request_id) RETURNING grant_id INTO l_id;
        MERGE INTO ro_wallet w USING dual ON (w.player_id = p_player_id AND w.currency = l_event.currency)
        WHEN MATCHED THEN UPDATE SET balance = balance + l_amount, version = version + 1
            WHERE balance + l_amount <= l_limit
        WHEN NOT MATCHED THEN INSERT (player_id, currency, balance, version)
            VALUES (p_player_id, l_event.currency, l_amount, 1) WHERE l_amount <= l_limit;
        IF SQL%ROWCOUNT = 0 THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_limit); END IF;
        audit_entry('AWARD', 'GRANT', l_id, JSON_OBJECT('player_id' VALUE p_player_id, 'amount' VALUE l_amount));
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO ro_award_start;
            ro_errors_pkg.raise_error(ro_errors_pkg.c_event);
        WHEN DUP_VAL_ON_INDEX THEN
            ROLLBACK TO ro_award_start;
            ro_errors_pkg.raise_error(ro_errors_pkg.c_conflict);
        WHEN OTHERS THEN ROLLBACK TO ro_award_start; RAISE;
    END;

    PROCEDURE spend(p_player_id NUMBER, p_currency VARCHAR2, p_amount NUMBER, p_reason VARCHAR2) IS
        l_balance NUMBER;
        l_id NUMBER;
        l_status ro_player.status%TYPE;
    BEGIN
        SAVEPOINT ro_spend_start;
        IF p_amount IS NULL OR p_amount <= 0 OR p_amount <> TRUNC(p_amount)
            OR TRIM(p_reason) IS NULL OR LENGTHB(p_reason) > 120 OR p_currency IS NULL THEN
            ro_errors_pkg.raise_error(ro_errors_pkg.c_invalid);
        END IF;
        BEGIN
            SELECT balance INTO l_balance FROM ro_wallet
            WHERE player_id = p_player_id AND currency = p_currency FOR UPDATE;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN l_balance := get_balance(p_player_id, p_currency);
        END;
        -- Check eligibility after any wait on the wallet, without taking locks in reverse order.
        SELECT status INTO l_status FROM ro_player WHERE player_id = p_player_id;
        IF l_status <> 'ACTIVE' THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_player); END IF;
        IF l_balance < p_amount THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_funds); END IF;
        UPDATE ro_wallet SET balance = balance - p_amount, version = version + 1
        WHERE player_id = p_player_id AND currency = p_currency;
        INSERT INTO ro_spend(player_id, currency, amount, reason)
        VALUES (p_player_id, p_currency, p_amount, p_reason) RETURNING spend_id INTO l_id;
        audit_entry('SPEND', 'SPEND', l_id, JSON_OBJECT('player_id' VALUE p_player_id, 'amount' VALUE p_amount));
    EXCEPTION
        WHEN OTHERS THEN ROLLBACK TO ro_spend_start; RAISE;
    END;

    FUNCTION get_balance(p_player_id NUMBER, p_currency VARCHAR2) RETURN NUMBER IS
        l_balance NUMBER;
    BEGIN
        SELECT balance INTO l_balance FROM ro_balance_v WHERE player_id = p_player_id AND currency = p_currency;
        RETURN l_balance;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN ro_errors_pkg.raise_error(ro_errors_pkg.c_missing);
    END;
END ro_rewards_pkg;
/
