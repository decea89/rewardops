CREATE TABLE ro_region (
    code VARCHAR2(8) PRIMARY KEY,
    name VARCHAR2(60) NOT NULL UNIQUE
);
CREATE TABLE ro_currency (
    code VARCHAR2(12) PRIMARY KEY,
    name VARCHAR2(60) NOT NULL UNIQUE,
    max_balance NUMBER NOT NULL CHECK (max_balance BETWEEN 1 AND 999999999999 AND max_balance = TRUNC(max_balance))
);
CREATE TABLE ro_player (
    player_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    alias VARCHAR2(40) NOT NULL UNIQUE,
    region VARCHAR2(8) NOT NULL REFERENCES ro_region,
    status VARCHAR2(8) DEFAULT 'ACTIVE' NOT NULL CHECK (status IN ('ACTIVE','BANNED','DELETED')),
    created_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);
CREATE INDEX ro_player_region_ix ON ro_player(region, status);
CREATE TABLE ro_reward_event (
    event_key VARCHAR2(40) PRIMARY KEY,
    description VARCHAR2(200) NOT NULL,
    currency VARCHAR2(12) NOT NULL REFERENCES ro_currency,
    default_amount NUMBER NOT NULL CHECK (default_amount > 0 AND default_amount = TRUNC(default_amount)),
    valid_from TIMESTAMP NOT NULL,
    valid_to TIMESTAMP NOT NULL,
    active CHAR(1) DEFAULT 'Y' NOT NULL CHECK (active IN ('Y','N')),
    UNIQUE (event_key, currency),
    CHECK (valid_to > valid_from)
);
CREATE INDEX ro_event_currency_ix ON ro_reward_event(currency);
CREATE TABLE ro_wallet (
    player_id NUMBER REFERENCES ro_player,
    currency VARCHAR2(12) REFERENCES ro_currency,
    balance NUMBER DEFAULT 0 NOT NULL CHECK (balance >= 0 AND balance = TRUNC(balance)),
    version NUMBER DEFAULT 0 NOT NULL,
    PRIMARY KEY (player_id, currency)
);
CREATE INDEX ro_wallet_currency_ix ON ro_wallet(currency);
CREATE TABLE ro_grant (
    grant_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    player_id NUMBER NOT NULL REFERENCES ro_player,
    event_key VARCHAR2(40) NOT NULL,
    currency VARCHAR2(12) NOT NULL REFERENCES ro_currency,
    amount NUMBER NOT NULL CHECK (amount > 0 AND amount = TRUNC(amount)),
    granted_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    request_id VARCHAR2(64) UNIQUE,
    CONSTRAINT ro_once UNIQUE (player_id, event_key),
    FOREIGN KEY (event_key, currency) REFERENCES ro_reward_event(event_key, currency)
);
CREATE INDEX ro_grant_event_ix ON ro_grant(event_key, currency);
CREATE INDEX ro_grant_currency_ix ON ro_grant(currency);
CREATE INDEX ro_grant_time_ix ON ro_grant(granted_at);
CREATE TABLE ro_spend (
    spend_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    player_id NUMBER NOT NULL REFERENCES ro_player,
    currency VARCHAR2(12) NOT NULL REFERENCES ro_currency,
    amount NUMBER NOT NULL CHECK (amount > 0 AND amount = TRUNC(amount)),
    reason VARCHAR2(120) NOT NULL,
    spent_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);
CREATE INDEX ro_spend_player_ix ON ro_spend(player_id, currency);
CREATE INDEX ro_spend_currency_ix ON ro_spend(currency);
CREATE TABLE ro_audit_log (
    audit_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    who VARCHAR2(128) NOT NULL,
    action VARCHAR2(30) NOT NULL,
    entity VARCHAR2(30) NOT NULL,
    entity_id NUMBER NOT NULL,
    payload CLOB NOT NULL CHECK (payload IS JSON),
    logged_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL
);
CREATE TABLE ro_batch_run (
    run_id NUMBER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    event_key VARCHAR2(40) NOT NULL REFERENCES ro_reward_event,
    region VARCHAR2(8) NOT NULL REFERENCES ro_region,
    started_at TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    finished_at TIMESTAMP,
    succeeded NUMBER DEFAULT 0 NOT NULL,
    failed NUMBER DEFAULT 0 NOT NULL
);
CREATE INDEX ro_run_event_ix ON ro_batch_run(event_key);
CREATE INDEX ro_run_region_ix ON ro_batch_run(region);
CREATE TABLE ro_batch_error (
    run_id NUMBER REFERENCES ro_batch_run,
    player_id NUMBER REFERENCES ro_player,
    error_code NUMBER NOT NULL,
    detail VARCHAR2(512) NOT NULL,
    PRIMARY KEY (run_id, player_id)
);
CREATE INDEX ro_error_player_ix ON ro_batch_error(player_id);
COMMENT ON TABLE ro_region IS 'Campaign and ranking partition';
COMMENT ON TABLE ro_currency IS 'Independent, indivisible units of account';
COMMENT ON TABLE ro_player IS 'Player identities retained after soft deletion';
COMMENT ON TABLE ro_reward_event IS 'Campaign configuration with a half-open eligibility window';
COMMENT ON TABLE ro_wallet IS 'Current balance, serialized by player and currency';
COMMENT ON TABLE ro_grant IS 'Credit ledger, one entry per player and event';
COMMENT ON TABLE ro_spend IS 'Debit ledger, amounts stored as positive units';
COMMENT ON TABLE ro_audit_log IS 'Accepted operations, including transactions later rolled back';
COMMENT ON TABLE ro_batch_run IS 'One regional campaign execution';
COMMENT ON TABLE ro_batch_error IS 'Rejected players for a campaign execution';
COMMENT ON COLUMN ro_wallet.version IS 'Incremented once per ledger movement';
COMMENT ON COLUMN ro_grant.request_id IS 'Optional globally unique request key';
COMMENT ON COLUMN ro_reward_event.valid_to IS 'Exclusive end of eligibility';
COMMENT ON COLUMN ro_batch_run.succeeded IS 'New credits, excluding duplicates';
