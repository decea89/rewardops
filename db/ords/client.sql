SET SERVEROUTPUT ON FEEDBACK OFF
DECLARE
    l_client ords_types.t_client_credentials;
    l_exists NUMBER;
BEGIN
    SELECT COUNT(*) INTO l_exists FROM user_ords_clients WHERE name = 'ro.smoke';
    IF l_exists > 0 THEN ords_security.delete_client(p_name => 'ro.smoke'); END IF;
    l_client := ords_security.register_client(p_name => 'ro.smoke', p_grant_type => 'client_credentials',
        p_support_email => 'local@example.invalid', p_description => 'Ephemeral integration client',
        p_client_secret => ords_types.oauth_client_secret(p_secret => RAWTOHEX(SYS_GUID())),
        p_privilege_names => 'ro.access');
    ords_security.grant_client_role(p_client_name => 'ro.smoke', p_role_name => 'ro.operator');
    COMMIT;
    DBMS_OUTPUT.PUT_LINE(l_client.client_key.client_id || ':' || l_client.client_secret.secret);
END;
/
