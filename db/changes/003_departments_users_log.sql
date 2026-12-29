-- v1.1  Departments, users and a request log
-- Keeps the old department and owner_user columns so the v1.0 pages still work.
-- 005_drop_old_columns.sql removes them once the new pages are in.

create table dr_departments (
  department_id  number generated always as identity,
  name           varchar2(100) not null,
  constraint dr_departments_pk       primary key (department_id),
  constraint dr_departments_name_uk  unique (name)
);

create table dr_users (
  username       varchar2(100) not null,
  full_name      varchar2(200) not null,
  department_id  number,
  role           varchar2(20)  default 'REQUESTER' not null,
  constraint dr_users_pk             primary key (username),
  constraint dr_users_department_fk  foreign key (department_id) references dr_departments (department_id),
  constraint dr_users_username_ck    check (username = upper(username)),
  constraint dr_users_role_ck        check (role in ('REQUESTER', 'APPROVER', 'ADMIN')),
  constraint dr_users_approver_ck    check (role <> 'APPROVER' or department_id is not null)
);

create index dr_users_department_ix on dr_users (department_id);

create table dr_request_log (
  log_id       number generated always as identity,
  request_id   number        not null,
  action_code  varchar2(20)  not null,
  actor        varchar2(100) not null,
  note         varchar2(1000),
  created_on   date          default sysdate not null,
  constraint dr_request_log_pk          primary key (log_id),
  constraint dr_request_log_request_fk  foreign key (request_id) references dr_requests (request_id),
  constraint dr_request_log_actor_fk    foreign key (actor) references dr_users (username),
  constraint dr_request_log_action_ck   check (action_code in ('SUBMITTED', 'APPROVED', 'RETURNED', 'RESUBMITTED'))
);

create index dr_request_log_request_ix on dr_request_log (request_id);

alter table dr_datasets add (
  department_id  number,
  review_note    varchar2(1000),
  published_by   varchar2(100),
  published_on   date
);

-- New code doesn't fill these any more
alter table dr_datasets modify (department null, owner_user null);

alter table dr_datasets drop constraint dr_datasets_status_ck;

alter table dr_datasets add constraint dr_datasets_status_ck
  check (status in ('DRAFT', 'IN_REVIEW', 'PUBLISHED'));


-- Move the old data

insert into dr_departments (name)
select distinct department
from   dr_datasets;

update dr_datasets d
set    d.department_id = (select p.department_id
                          from   dr_departments p
                          where  p.name = d.department);

-- Dataset owners become approvers.
-- A user has one department, so we take the one of their first dataset.
insert into dr_users (username, full_name, department_id, role)
select owner_user,
       initcap(regexp_substr(owner_user, '^[^@]+')),
       min(department_id) keep (dense_rank first order by dataset_id),
       'APPROVER'
from   dr_datasets
group  by owner_user;

-- Everyone else who used v1.0. An admin can set their department later.
insert into dr_users (username, full_name)
select username,
       initcap(regexp_substr(username, '^[^@]+'))
from   (select requester as username from dr_requests
        union
        select decided_by from dr_requests where decided_by is not null) u
where  not exists (select null from dr_users x where x.username = u.username);

-- v1.0 had no log, so we build one from what we know
insert into dr_request_log (request_id, action_code, actor, created_on)
select request_id, 'SUBMITTED', requester, created_on
from   dr_requests
order  by request_id;

insert into dr_request_log (request_id, action_code, actor, note, created_on)
select request_id, status, decided_by, return_reason, decided_on
from   dr_requests
where  status in ('APPROVED', 'RETURNED')
order  by request_id;

commit;


alter table dr_datasets add constraint dr_datasets_department_fk
  foreign key (department_id) references dr_departments (department_id);

alter table dr_datasets add constraint dr_datasets_published_by_fk
  foreign key (published_by) references dr_users (username);

create index dr_datasets_department_ix on dr_datasets (department_id);

alter table dr_requests add constraint dr_requests_requester_fk
  foreign key (requester) references dr_users (username);

alter table dr_requests add constraint dr_requests_decided_by_fk
  foreign key (decided_by) references dr_users (username);
