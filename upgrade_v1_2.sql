-- Takes the database from v1.1 to v1.2. Run it from the project root in SQLcl:
--   @upgrade_v1_2.sql
-- Then import the new app. See README.md.

whenever sqlerror exit failure rollback

@db/changes/006_sharing_report.sql

@db/packages/user_api.pks
@db/packages/user_api.pkb

-- The APIs. The schema must be enabled for ORDS. An APEX workspace schema usually is.
@db/ords/data_requests_api.sql

-- Production only. The demo leaves the sharing API open.
-- @db/ords/protect_sharing_api.sql
