SET VERIFY OFF
DECLARE
    l_exists NUMBER;
BEGIN
    SELECT COUNT(*) INTO l_exists FROM dba_users WHERE username = 'REWARDOPS';
    IF l_exists = 0 THEN
        EXECUTE IMMEDIATE 'CREATE USER rewardops IDENTIFIED BY "&1" QUOTA 500M ON users';
    END IF;
END;
/
GRANT CREATE SESSION, CREATE TABLE, CREATE SEQUENCE, CREATE VIEW, CREATE PROCEDURE, CREATE TRIGGER TO rewardops;
GRANT SELECT ON sys.v_$session TO rewardops;
GRANT SELECT ON sys.v_$sql TO rewardops;
GRANT SELECT ON sys.v_$sql_plan TO rewardops;
GRANT SELECT ON sys.v_$sql_plan_statistics_all TO rewardops;
