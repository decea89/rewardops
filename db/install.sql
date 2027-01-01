WHENEVER SQLERROR EXIT FAILURE ROLLBACK
SET DEFINE OFF
-- This is a bootstrap, not a migration. A partial schema must fail closed.
COLUMN bootstrap NEW_VALUE script_name NOPRINT
SET DEFINE ON
SELECT CASE COUNT(*) WHEN 0 THEN '01_tables/schema.sql' ELSE '00_setup/check.sql' END bootstrap
FROM user_tables WHERE table_name = 'RO_PLAYER';
@@&script_name
SET DEFINE OFF
@@02_views/views.sql
@@03_packages/ro_errors_pkg.pks
@@03_packages/ro_errors_pkg.pkb
@@03_packages/ro_player_pkg.pks
@@03_packages/ro_player_pkg.pkb
@@03_packages/ro_rewards_pkg.pks
@@03_packages/ro_rewards_pkg.pkb
@@03_packages/ro_batch_pkg.pks
@@03_packages/ro_batch_pkg.pkb
@@03_packages/ro_report_pkg.pks
@@03_packages/ro_report_pkg.pkb
@@04_triggers/player.sql
@@00_setup/verify.sql
