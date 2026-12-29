-- Installs the database objects. Run it from the project root in SQLcl:
--   @install.sql
-- Then import the app folder. See README.md.

whenever sqlerror exit failure rollback

@db/changes/001_create_tables.sql
@db/packages/request_api.pks
@db/packages/request_api.pkb
@db/packages/app_errors.pks
@db/packages/app_errors.pkb

-- Demo data. Leave this out in production.
@db/changes/002_demo_data.sql
