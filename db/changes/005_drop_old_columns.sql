-- v1.1  The pages don't use these columns any more

alter table dr_datasets modify (department_id not null);

alter table dr_datasets drop constraint dr_datasets_owner_ck;

alter table dr_datasets drop (department, owner_user);
