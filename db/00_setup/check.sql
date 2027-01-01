DECLARE
    l_count NUMBER;
BEGIN
    SELECT COUNT(*) INTO l_count FROM user_tables WHERE table_name IN
        ('RO_REGION','RO_CURRENCY','RO_PLAYER','RO_REWARD_EVENT','RO_WALLET','RO_GRANT',
         'RO_SPEND','RO_AUDIT_LOG','RO_BATCH_RUN','RO_BATCH_ERROR');
    IF l_count <> 10 THEN
        RAISE_APPLICATION_ERROR(-20999, 'Incomplete schema. Check the previous installation.');
    END IF;
END;
/
