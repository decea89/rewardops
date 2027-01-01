CREATE OR REPLACE PACKAGE ro_rewards_pkg AS
    PROCEDURE award(p_player_id NUMBER, p_event_key VARCHAR2, p_amount NUMBER DEFAULT NULL,
        p_request_id VARCHAR2 DEFAULT NULL);
    PROCEDURE spend(p_player_id NUMBER, p_currency VARCHAR2, p_amount NUMBER, p_reason VARCHAR2);
    FUNCTION get_balance(p_player_id NUMBER, p_currency VARCHAR2) RETURN NUMBER;
    PROCEDURE audit_entry(p_action VARCHAR2, p_entity VARCHAR2, p_id NUMBER, p_payload VARCHAR2);
END ro_rewards_pkg;
/
