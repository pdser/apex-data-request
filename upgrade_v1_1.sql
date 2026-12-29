-- Takes the database from v1.0 to v1.1. Run it from the project root in SQLcl:
--   @upgrade_v1_1.sql
-- Take a backup first. Import the new app straight after. See README.md.

whenever sqlerror exit failure rollback

@db/changes/003_departments_users_log.sql

-- Demo users. Leave this out in production.
@db/changes/004_demo_users.sql

@db/packages/user_api.pks
@db/packages/user_api.pkb
@db/packages/dataset_api.pks
@db/packages/dataset_api.pkb
@db/packages/request_api.pks
@db/packages/request_api.pkb

@db/changes/005_drop_old_columns.sql
