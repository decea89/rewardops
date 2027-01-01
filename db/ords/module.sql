SET DEFINE OFF
DECLARE
    l_roles owa.vc_arr;
    l_patterns owa.vc_arr;
    l_modules owa.vc_arr;
    l_exists NUMBER;
BEGIN
    ords.enable_schema(p_enabled => TRUE, p_url_mapping_pattern => 'rewardops',
        p_url_mapping_type => 'BASE_PATH', p_auto_rest_auth => TRUE);
    ords.define_module(p_module_name => 'ro.v1', p_base_path => '/v1/');
    ords.define_template(p_module_name => 'ro.v1', p_pattern => 'players/:id/balance');
    ords.define_handler(p_module_name => 'ro.v1', p_pattern => 'players/:id/balance',
        p_method => 'GET', p_source_type => ords.source_type_collection_feed,
        p_source => 'SELECT player_id, currency, balance balance_amount FROM ro_balance_v
            WHERE player_id = :id ORDER BY currency');
    ords.define_template(p_module_name => 'ro.v1', p_pattern => 'leaderboard/:region');
    ords.define_handler(p_module_name => 'ro.v1', p_pattern => 'leaderboard/:region',
        p_method => 'GET', p_source_type => ords.source_type_collection_feed,
        p_source => q'[SELECT player_id, alias, balance, rank_no FROM ro_leaderboard_v
            WHERE region = :region AND currency = 'GOLD' AND row_no <= 10 ORDER BY row_no]');
    ords.define_template(p_module_name => 'ro.v1', p_pattern => 'grants');
    ords.define_handler(p_module_name => 'ro.v1', p_pattern => 'grants', p_method => 'POST',
        p_source_type => ords.source_type_plsql, p_mimes_allowed => 'application/json',
        p_source => q'~
DECLARE
    l_body CLOB := :body_text;
    l_player NUMBER;
    l_key VARCHAR2(4000);
    l_amount NUMBER;
    l_request VARCHAR2(4000);
    l_count NUMBER;
BEGIN
    SELECT JSON_VALUE(l_body, '$.player_id' RETURNING NUMBER ERROR ON ERROR),
        JSON_VALUE(l_body, '$.event_key' ERROR ON ERROR),
        JSON_VALUE(l_body, '$.amount' RETURNING NUMBER ERROR ON ERROR NULL ON EMPTY),
        JSON_VALUE(l_body, '$.request_id' ERROR ON ERROR NULL ON EMPTY)
    INTO l_player, l_key, l_amount, l_request FROM dual;
    -- Serialize the existence check with the package write for a reliable 201/200.
    SELECT player_id INTO l_player FROM ro_player WHERE player_id = l_player FOR UPDATE;
    SELECT COUNT(*) INTO l_count FROM ro_grant WHERE player_id = l_player AND event_key = TRIM(l_key);
    ro_rewards_pkg.award(l_player, l_key, l_amount, l_request);
    :status_code := CASE WHEN l_count = 0 THEN 201 ELSE 200 END;
    COMMIT;
EXCEPTION
    WHEN NO_DATA_FOUND THEN ROLLBACK; :status_code := 400;
    WHEN OTHERS THEN
        ROLLBACK;
        IF SQLCODE = ro_errors_pkg.c_conflict THEN :status_code := 409;
        ELSIF SQLCODE BETWEEN -20007 AND -20001 OR SQLCODE IN (-40441,-40462,-40456,-40478,-1722,-6502) THEN
            :status_code := 400;
        ELSE RAISE;
        END IF;
END;~');
    SELECT COUNT(*) INTO l_exists FROM user_ords_roles WHERE name = 'ro.operator';
    IF l_exists = 0 THEN ords.create_role('ro.operator'); END IF;
    l_roles(1) := 'ro.operator';
    l_modules(1) := 'ro.v1';
    ords.define_privilege(p_privilege_name => 'ro.access', p_roles => l_roles,
        p_patterns => l_patterns, p_modules => l_modules, p_label => 'RewardOps operator');
    COMMIT;
END;
/
