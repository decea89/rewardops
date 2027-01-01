SET SERVEROUTPUT ON SIZE UNLIMITED
@@economy.sql
@@../00_setup/verify.sql
EXEC ut.run('rewardops.ro_test_economy');
