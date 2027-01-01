CREATE OR REPLACE TRIGGER ro_player_status_trg
AFTER UPDATE OF status ON ro_player FOR EACH ROW
WHEN (OLD.status <> NEW.status)
BEGIN
    ro_rewards_pkg.audit_entry('STATUS', 'PLAYER', :NEW.player_id,
        JSON_OBJECT('before' VALUE :OLD.status, 'after' VALUE :NEW.status));
END;
/
