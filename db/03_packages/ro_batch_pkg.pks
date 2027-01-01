CREATE OR REPLACE PACKAGE ro_batch_pkg AS
    PROCEDURE award_campaign(p_event_key VARCHAR2, p_region VARCHAR2);
END ro_batch_pkg;
/
