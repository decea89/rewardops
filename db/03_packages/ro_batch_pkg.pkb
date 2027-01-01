CREATE OR REPLACE PACKAGE BODY ro_batch_pkg AS
    PROCEDURE award_campaign(p_event_key VARCHAR2, p_region VARCHAR2) IS
        CURSOR players IS SELECT player_id FROM ro_player WHERE region = p_region
            AND status = 'ACTIVE' ORDER BY player_id FOR UPDATE;
        TYPE numbers IS TABLE OF NUMBER INDEX BY PLS_INTEGER;
        l_ids numbers;
        l_codes numbers;
        l_ok numbers;
        l_run NUMBER;
        l_success NUMBER := 0;
        l_failed NUMBER := 0;
        l_currency ro_currency.code%TYPE;
        l_amount NUMBER;
        l_limit NUMBER;
        e_bulk EXCEPTION;
        PRAGMA EXCEPTION_INIT(e_bulk, -24381);
    BEGIN
        SAVEPOINT ro_campaign;
        SELECT e.currency, e.default_amount, c.max_balance INTO l_currency, l_amount, l_limit
        FROM ro_reward_event e JOIN ro_currency c ON c.code = e.currency
        WHERE e.event_key = p_event_key AND e.active = 'Y'
            AND SYSTIMESTAMP >= e.valid_from AND SYSTIMESTAMP < e.valid_to;
        INSERT INTO ro_batch_run(event_key, region) VALUES (p_event_key, p_region) RETURNING run_id INTO l_run;
        OPEN players;
        LOOP
            FETCH players BULK COLLECT INTO l_ids LIMIT 250;
            EXIT WHEN l_ids.COUNT = 0;
            l_codes.DELETE;
            l_ok.DELETE;
            BEGIN
                FORALL i IN 1 .. l_ids.COUNT SAVE EXCEPTIONS
                    INSERT INTO ro_grant(player_id, event_key, currency, amount)
                    SELECT l_ids(i), p_event_key, l_currency, l_amount FROM dual
                    WHERE NVL((SELECT balance FROM ro_wallet
                        WHERE player_id = l_ids(i) AND currency = l_currency), 0) + l_amount <= l_limit;
            EXCEPTION
                WHEN e_bulk THEN
                    FOR j IN 1 .. SQL%BULK_EXCEPTIONS.COUNT LOOP
                        l_codes(SQL%BULK_EXCEPTIONS(j).ERROR_INDEX) := -SQL%BULK_EXCEPTIONS(j).ERROR_CODE;
                    END LOOP;
            END;
            -- Preserve bulk attributes before any subsequent SQL replaces them.
            FOR i IN 1 .. l_ids.COUNT LOOP
                IF SQL%BULK_ROWCOUNT(i) = 1 THEN
                    l_ok(l_ok.COUNT + 1) := l_ids(i);
                ELSIF NOT l_codes.EXISTS(i) THEN
                    l_codes(i) := ro_errors_pkg.c_limit;
                END IF;
            END LOOP;
            FOR i IN 1 .. l_ids.COUNT LOOP
                IF l_codes.EXISTS(i) THEN
                    INSERT INTO ro_batch_error VALUES (l_run, l_ids(i), l_codes(i),
                        CASE l_codes(i) WHEN -1 THEN 'Already awarded'
                        WHEN -20006 THEN 'Balance limit exceeded' ELSE 'Insert failed' END);
                END IF;
            END LOOP;
            FORALL i IN 1 .. l_ok.COUNT
                MERGE INTO ro_wallet w USING (SELECT l_ok(i) id FROM dual) s
                ON (w.player_id = s.id AND w.currency = l_currency)
                WHEN MATCHED THEN UPDATE SET balance = balance + l_amount, version = version + 1
                WHEN NOT MATCHED THEN INSERT (player_id, currency, balance, version)
                    VALUES (s.id, l_currency, l_amount, 1);
            l_success := l_success + l_ok.COUNT;
            l_failed := l_failed + l_codes.COUNT;
        END LOOP;
        CLOSE players;
        UPDATE ro_batch_run SET succeeded = l_success, failed = l_failed, finished_at = SYSTIMESTAMP
        WHERE run_id = l_run;
        ro_rewards_pkg.audit_entry('CAMPAIGN','RUN',l_run,
            JSON_OBJECT('succeeded' VALUE l_success, 'failed' VALUE l_failed));
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            ROLLBACK TO ro_campaign;
            ro_errors_pkg.raise_error(ro_errors_pkg.c_event);
        WHEN OTHERS THEN ROLLBACK TO ro_campaign; RAISE;
    END;
END ro_batch_pkg;
/
