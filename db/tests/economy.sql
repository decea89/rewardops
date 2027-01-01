CREATE OR REPLACE PACKAGE ro_test_economy AS
    --%suite(Reward economy)

    --%beforeeach
    PROCEDURE fixture;

    --%test(zero award)
    --%throws(-20001)
    PROCEDURE zero_award;

    --%test(negative award)
    --%throws(-20001)
    PROCEDURE negative_award;

    --%test(fraction award)
    --%throws(-20001)
    PROCEDURE fraction_award;

    --%test(blank event)
    --%throws(-20001)
    PROCEDURE blank_event;

    --%test(long event)
    --%throws(-20001)
    PROCEDURE long_event;

    --%test(blank request)
    --%throws(-20001)
    PROCEDURE blank_request;

    --%test(missing player)
    --%throws(-20007)
    PROCEDURE missing_player;

    --%test(unknown event)
    --%throws(-20004)
    PROCEDURE unknown_event;

    --%test(disabled event)
    --%throws(-20004)
    PROCEDURE disabled_event;

    --%test(expired event)
    --%throws(-20004)
    PROCEDURE expired_event;

    --%test(future event)
    --%throws(-20004)
    PROCEDURE future_event;

    --%test(banned award)
    --%throws(-20003)
    PROCEDURE banned_award;

    --%test(deleted award)
    --%throws(-20003)
    PROCEDURE deleted_award;

    --%test(banned spend)
    --%throws(-20003)
    PROCEDURE banned_spend;

    --%test(cap)
    --%throws(-20006)
    PROCEDURE cap;

    --%test(different amount)
    --%throws(-20002)
    PROCEDURE different_amount;

    --%test(request collision)
    --%throws(-20002)
    PROCEDURE request_collision;

    --%test(changed request)
    --%throws(-20002)
    PROCEDURE changed_request;

    --%test(zero spend)
    --%throws(-20001)
    PROCEDURE zero_spend;

    --%test(negative spend)
    --%throws(-20001)
    PROCEDURE negative_spend;

    --%test(fraction spend)
    --%throws(-20001)
    PROCEDURE fraction_spend;

    --%test(null spend)
    --%throws(-20001)
    PROCEDURE null_spend;

    --%test(blank reason)
    --%throws(-20001)
    PROCEDURE blank_reason;

    --%test(unknown currency)
    --%throws(-20007)
    PROCEDURE unknown_currency;

    --%test(overspend)
    --%throws(-20005)
    PROCEDURE overspend;

    --%test(invalid campaign)
    --%throws(-20004)
    PROCEDURE invalid_campaign;

    --%test(bad alias)
    --%throws(-20001)
    PROCEDURE bad_alias;

    --%test(duplicate alias)
    --%throws(-20001)
    PROCEDURE duplicate_alias;

    --%test(unknown alias)
    --%throws(-20007)
    PROCEDURE unknown_alias;

    --%test(retry)
    PROCEDURE retry;

    --%test(request retry)
    PROCEDURE request_retry;

    --%test(spending)
    PROCEDURE spending;

    --%test(empty wallet)
    PROCEDURE empty_wallet;

    --%test(reconciles)
    PROCEDURE reconciles;

    --%test(drift)
    PROCEDURE drift;

    --%test(batch partial)
    PROCEDURE batch_partial;

    --%test(audit survives)
    PROCEDURE audit_survives;

    --%test(status audit)
    PROCEDURE status_audit;
END;
/
CREATE OR REPLACE PACKAGE BODY ro_test_economy AS
    PROCEDURE fixture IS
    BEGIN
        INSERT INTO ro_reward_event VALUES ('UT_CREDIT','Test credit','GOLD',100,
            SYSTIMESTAMP - INTERVAL '1' DAY, SYSTIMESTAMP + INTERVAL '1' DAY, 'Y');
    END;

    FUNCTION gold RETURN NUMBER IS
    BEGIN
        RETURN ro_rewards_pkg.get_balance(1, 'GOLD');
    END;

    PROCEDURE zero_award IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', 0, NULL);
    END;

    PROCEDURE negative_award IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', -1, NULL);
    END;

    PROCEDURE fraction_award IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', 0.1, NULL);
    END;

    PROCEDURE blank_event IS
    BEGIN
        ro_rewards_pkg.award(1, ' ', 1, NULL);
    END;

    PROCEDURE long_event IS
    BEGIN
        ro_rewards_pkg.award(1, 'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX', 1, NULL);
    END;

    PROCEDURE blank_request IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', 1, ' ');
    END;

    PROCEDURE missing_player IS
    BEGIN
        ro_rewards_pkg.award(-1, 'UT_CREDIT', 1, NULL);
    END;

    PROCEDURE unknown_event IS
    BEGIN
        ro_rewards_pkg.award(1, 'MISSING', 1, NULL);
    END;

    PROCEDURE disabled_event IS
    BEGIN
        UPDATE ro_reward_event SET active = 'N' WHERE event_key = 'UT_CREDIT';
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
    END;

    PROCEDURE expired_event IS
    BEGIN
        UPDATE ro_reward_event SET valid_from = SYSTIMESTAMP - INTERVAL '2' DAY, valid_to = SYSTIMESTAMP - INTERVAL '1' DAY WHERE event_key = 'UT_CREDIT';
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
    END;

    PROCEDURE future_event IS
    BEGIN
        UPDATE ro_reward_event SET valid_from = SYSTIMESTAMP + INTERVAL '1' DAY, valid_to = SYSTIMESTAMP + INTERVAL '2' DAY WHERE event_key = 'UT_CREDIT';
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
    END;

    PROCEDURE banned_award IS
    BEGIN
        ro_player_pkg.ban(1);
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
    END;

    PROCEDURE deleted_award IS
    BEGIN
        ro_player_pkg.soft_delete(1);
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
    END;

    PROCEDURE banned_spend IS
    BEGIN
        ro_player_pkg.ban(1);
        ro_rewards_pkg.spend(1, 'GOLD', 1, 'shop');
    END;

    PROCEDURE cap IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', 1000001, NULL);
    END;

    PROCEDURE different_amount IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', 5, NULL);
        ro_rewards_pkg.award(1, 'UT_CREDIT', 6, NULL);
    END;

    PROCEDURE request_collision IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', 5, 'same');
        ro_rewards_pkg.award(2, 'UT_CREDIT', 5, 'same');
    END;

    PROCEDURE changed_request IS
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', 5, 'A');
        ro_rewards_pkg.award(1, 'UT_CREDIT', 5, 'B');
    END;

    PROCEDURE zero_spend IS
    BEGIN
        ro_rewards_pkg.spend(1, 'GOLD', 0, 'shop');
    END;

    PROCEDURE negative_spend IS
    BEGIN
        ro_rewards_pkg.spend(1, 'GOLD', -1, 'shop');
    END;

    PROCEDURE fraction_spend IS
    BEGIN
        ro_rewards_pkg.spend(1, 'GOLD', 0.1, 'shop');
    END;

    PROCEDURE null_spend IS
    BEGIN
        ro_rewards_pkg.spend(1, 'GOLD', NULL, 'shop');
    END;

    PROCEDURE blank_reason IS
    BEGIN
        ro_rewards_pkg.spend(1, 'GOLD', 1, ' ');
    END;

    PROCEDURE unknown_currency IS
    BEGIN
        ro_rewards_pkg.spend(1, 'FAKE', 1, 'x');
    END;

    PROCEDURE overspend IS
    BEGIN
        ro_rewards_pkg.spend(1, 'GOLD', 1000002, 'shop');
    END;

    PROCEDURE invalid_campaign IS
    BEGIN
        ro_batch_pkg.award_campaign('BAD','ES');
    END;

    PROCEDURE bad_alias IS
        l_n NUMBER;
    BEGIN
        ro_player_pkg.create_player(' ', 'ES', l_n);
    END;

    PROCEDURE duplicate_alias IS
        l_n NUMBER;
    BEGIN
        ro_player_pkg.create_player('Player0001', 'ES', l_n);
    END;

    PROCEDURE unknown_alias IS
        l_player ro_player%ROWTYPE;
    BEGIN
        l_player := ro_player_pkg.get_by_alias('missing');
    END;

    PROCEDURE retry IS
        l_n NUMBER;
    BEGIN
        l_n := gold;
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
        ut.expect(gold).to_equal(l_n + 100);
    END;

    PROCEDURE request_retry IS
        l_n NUMBER;
    BEGIN
        l_n := gold;
        ro_rewards_pkg.award(1, 'UT_CREDIT', 7, 'retry');
        ro_rewards_pkg.award(1, 'UT_CREDIT', 7, 'retry');
        ut.expect(gold).to_equal(l_n + 7);
    END;

    PROCEDURE spending IS
        l_n NUMBER;
    BEGIN
        l_n := gold;
        ro_rewards_pkg.spend(1, 'GOLD', 5, 'shop');
        ut.expect(gold).to_equal(l_n - 5);
    END;

    PROCEDURE empty_wallet IS
        l_n NUMBER;
        l_player ro_player%ROWTYPE;
    BEGIN
        ro_player_pkg.create_player('Fresh', 'ES', l_n);
        l_player := ro_player_pkg.get_by_alias('Fresh');
        ut.expect(l_player.player_id).to_equal(l_n);
        ut.expect(ro_rewards_pkg.get_balance(l_n, 'GOLD')).to_equal(0);
    END;

    PROCEDURE reconciles IS
        l_n NUMBER;
    BEGIN
        SELECT COUNT(*) INTO l_n FROM ro_reconciliation_v;
        ut.expect(l_n).to_equal(0);
    END;

    PROCEDURE drift IS
        l_n NUMBER;
    BEGIN
        UPDATE ro_wallet SET balance = balance + 1 WHERE player_id = 1 AND currency = 'GOLD';
        SELECT COUNT(*) INTO l_n FROM ro_reconciliation_v;
        ut.expect(l_n).to_equal(1);
    END;

    PROCEDURE batch_partial IS
        l_n NUMBER;
        l_result NUMBER;
    BEGIN
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
        ro_batch_pkg.award_campaign('UT_CREDIT','ES');
        SELECT MAX(run_id) INTO l_n FROM ro_batch_run;
        SELECT succeeded INTO l_result FROM ro_batch_run WHERE run_id = l_n AND failed = 1;
        DECLARE
            l_expected NUMBER;
        BEGIN
            SELECT COUNT(*) - 1 INTO l_expected FROM ro_player WHERE region = 'ES' AND status = 'ACTIVE';
            ut.expect(l_result).to_equal(l_expected);
        END;
        SELECT error_code INTO l_result FROM ro_batch_error WHERE run_id = l_n AND player_id = 1;
        ut.expect(l_result).to_equal(-1);
        reconciles;
    END;

    PROCEDURE audit_survives IS
        l_n NUMBER;
        l_result NUMBER;
    BEGIN
        SAVEPOINT ro_test;
        ro_rewards_pkg.award(1, 'UT_CREDIT', NULL, NULL);
        SELECT grant_id INTO l_n FROM ro_grant WHERE player_id = 1 AND event_key = 'UT_CREDIT';
        ROLLBACK TO ro_test;
        SELECT COUNT(*) INTO l_result FROM ro_audit_log WHERE action = 'AWARD' AND entity_id = l_n;
        ut.expect(l_result).to_equal(1);
    END;

    PROCEDURE status_audit IS
        l_n NUMBER;
        l_result NUMBER;
    BEGIN
        SELECT COUNT(*) INTO l_n FROM ro_audit_log WHERE action = 'STATUS';
        ro_player_pkg.ban(1);
        SELECT COUNT(*) INTO l_result FROM ro_audit_log WHERE action = 'STATUS';
        ut.expect(l_result).to_equal(l_n + 1);
    END;
END;
/
