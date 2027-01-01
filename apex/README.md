# Build the four-page operator console

This is a manual recipe. It has not been run in a hosted APEX workspace. Use only synthetic data. The hosted parsing schema is separate from the local Docker database.

## Workspace and access

1. Request a free workspace at [Oracle APEX](https://apex.oracle.com/). Select an empty parsing schema. In SQL Workshop → SQL Scripts, upload and run [schema.sql](../db/01_tables/schema.sql), [views.sql](../db/02_views/views.sql), then the [package files](../db/03_packages) in this order — errors, player, rewards, batch, report. Run each specification before its body. If the upload dialog filters extensions, paste the contents into a new SQL script.
2. Run the [trigger](../db/04_triggers/player.sql). Check `SELECT name, line, text FROM user_errors WHERE attribute = 'ERROR'`. Run [seed.sql](../db/05_seed/seed.sql) once. If hosted quotas restrict statistics gathering, omit just the DBMS_STATS call before loading. Do not run container user setup or utPLSQL installation on a shared service.
3. In App Builder create an application named RewardOps with Universal Theme and Oracle APEX Accounts authentication. Retain the home page as page 1. Create three blank pages numbered 2–4. Require authentication on all pages.
4. Under Shared Components → Application Access Control create a role with static ID `RO_OPERATOR`, and assign the operator's workspace username. Create an authorization scheme called **Reward operator**, type PL/SQL Function Returning Boolean, evaluated once per page view.

```sql
RETURN apex_acl.has_user_role(
    p_application_id => :APP_ID,
    p_user_name => :APP_USER,
    p_role_static_id => 'RO_OPERATOR');
```

Apply it to pages 1–4, their navigation entries and all submit processes. Keep the login page accessible. Use default output escaping, session state protection, and bind variables. Enable duplicate submission protection.

## 1 · Dashboard

Create two bar chart regions. Set the first series label to REGION and value to PLAYERS. Set the second label to CURRENCY and value to TOTAL. Keep units separate.

```sql
SELECT region, COUNT(*) players FROM ro_player
WHERE status = 'ACTIVE' GROUP BY region ORDER BY region
```

```sql
SELECT currency, SUM(balance) total FROM ro_wallet
GROUP BY currency ORDER BY currency
```

Add a Cards region using `SELECT COUNT(*) discrepancies FROM ro_reconciliation_v`. Set the title to DISCREPANCIES. A clean seed should show zero.

## 2 · Players

Add an Interactive Report with the following source.

```sql
SELECT player_id, alias, region, status, created_at FROM ro_player
```

On the same page add a Static Content region with P2_ALIAS (text, required, max 40) and P2_REGION (select list, required, SQL below). Add a CREATE_PLAYER submit button. Under Processing add an Execute Code process, When Button Pressed CREATE_PLAYER, with no automatic row processing.

```sql
SELECT name d, code r FROM ro_region ORDER BY name
```

```sql
DECLARE
    l_id NUMBER;
BEGIN
    ro_player_pkg.create_player(:P2_ALIAS, :P2_REGION, l_id);
    apex_application.g_print_success_message := 'Player created #' || l_id;
END;
```

Branch back to page 2 on success with page 2 cache cleared. Add a report link to page 3 setting P3_PLAYER_ID from #PLAYER_ID#.

## 3 · Grant reward

Create a Static Content region with required P3_PLAYER_ID (number, positive integer), required P3_EVENT_KEY (select list), optional P3_AMOUNT (number, minimum 1, whole units) and optional P3_REQUEST_ID (text, max 64). Use this event list.

```sql
SELECT description d, event_key r FROM ro_reward_event
WHERE active = 'Y' AND SYSTIMESTAMP >= valid_from AND SYSTIMESTAMP < valid_to
ORDER BY description
```

Add a GRANT_REWARD submit button and two validations. For the first use Rows Returned with the following query and associate the error “Select an active player” with P3_PLAYER_ID.

```sql
SELECT 1 FROM ro_player WHERE player_id = :P3_PLAYER_ID AND status = 'ACTIVE'
```

For the second use PL/SQL Expression with `:P3_AMOUNT IS NULL OR (:P3_AMOUNT > 0 AND :P3_AMOUNT = TRUNC(:P3_AMOUNT))`. Show “Enter a positive whole amount” on P3_AMOUNT. Set the process to run after validations on GRANT_REWARD.

```sql
BEGIN
    ro_rewards_pkg.award(:P3_PLAYER_ID, :P3_EVENT_KEY, :P3_AMOUNT, :P3_REQUEST_ID);
    apex_application.g_print_success_message := 'Reward accepted';
EXCEPTION
    WHEN OTHERS THEN
        IF SQLCODE BETWEEN -20007 AND -20001 THEN
            apex_error.add_error(
                p_message => SUBSTR(SQLERRM, 12),
                p_display_location => apex_error.c_inline_in_notification);
        ELSE
            RAISE;
        END IF;
END;
```

Add a Classic Report with `SELECT currency, balance FROM ro_balance_v WHERE player_id = :P3_PLAYER_ID`. Submit WELCOME twice with the same amount and request ID. The second submission must leave the balance unchanged. Change the amount to exercise the conflict path.

## 4 · Batch campaigns

Create required P4_REGION and P4_EVENT_KEY select lists using the region and event lists above. Add RUN_CAMPAIGN with a confirmation message naming the region. Run the following process only for this button, after validations.

```sql
BEGIN
    ro_batch_pkg.award_campaign(:P4_EVENT_KEY, :P4_REGION);
    apex_application.g_print_success_message := 'Campaign processed. Review the counts below.';
END;
```

Add two Interactive Reports.

```sql
SELECT run_id, region, event_key, started_at, finished_at, succeeded, failed
FROM ro_batch_run ORDER BY run_id DESC
```

```sql
SELECT run_id, player_id, error_code, detail FROM ro_batch_error ORDER BY run_id DESC, player_id
```

Let APEX control the submit transaction. Verify a user without the role cannot open the pages by URL. Verify WELCOME for ES after granting one player produces a duplicate for that player, credits the others and leaves zero reconciliation differences.

## Export

From the application Export wizard download a single application SQL file with private reports and user assignments excluded. Review it for workspace-specific values and credentials, save it under `apex/` using the assigned application ID, and put sanitized screenshots in [docs/screenshots](../docs/screenshots).
