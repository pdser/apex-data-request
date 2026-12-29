-- Installs the database objects on an empty schema. Run it from the project root in SQLcl:
--   @install.sql
-- Then import the app folder. See README.md.

whenever sqlerror exit failure rollback

@db/changes/001_create_tables.sql

-- Demo data. Leave this out in production.
@db/changes/002_demo_data.sql

@db/changes/003_departments_users_log.sql

-- Demo users. Leave this out in production.
@db/changes/004_demo_users.sql

@db/changes/005_drop_old_columns.sql

@db/packages/user_api.pks
@db/packages/user_api.pkb
@db/packages/dataset_api.pks
@db/packages/dataset_api.pkb
@db/packages/request_api.pks
@db/packages/request_api.pkb
@db/packages/app_errors.pks
@db/packages/app_errors.pkb
