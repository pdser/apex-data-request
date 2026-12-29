-- v1.0  Datasets and requests

create table dr_datasets (
  dataset_id   number generated always as identity,
  title        varchar2(200)  not null,
  description  varchar2(1000) not null,
  department   varchar2(100)  not null,
  owner_user   varchar2(100)  not null,
  status       varchar2(20)   default 'DRAFT' not null,
  created_on   date           default sysdate not null,
  constraint dr_datasets_pk         primary key (dataset_id),
  constraint dr_datasets_title_uk   unique (title),
  constraint dr_datasets_owner_ck   check (owner_user = upper(owner_user)),
  constraint dr_datasets_status_ck  check (status in ('DRAFT', 'PUBLISHED'))
);

create table dr_requests (
  request_id       number generated always as identity,
  dataset_id       number         not null,
  requester        varchar2(100)  not null,
  purpose          varchar2(1000) not null,
  requested_until  date           not null,
  status           varchar2(20)   default 'PENDING' not null,
  decided_by       varchar2(100),
  decided_on       date,
  return_reason    varchar2(1000),
  approved_until   date,
  created_on       date           default sysdate not null,
  constraint dr_requests_pk            primary key (request_id),
  constraint dr_requests_dataset_fk    foreign key (dataset_id) references dr_datasets (dataset_id),
  constraint dr_requests_requester_ck  check (requester = upper(requester)),
  constraint dr_requests_status_ck     check (status in ('PENDING', 'APPROVED', 'RETURNED')),
  constraint dr_requests_reason_ck     check (status <> 'RETURNED' or return_reason is not null),
  constraint dr_requests_until_ck      check (status <> 'APPROVED' or approved_until is not null)
);

create index dr_requests_dataset_ix on dr_requests (dataset_id);
create index dr_requests_requester_ix on dr_requests (requester);

-- One pending request per user and dataset
create unique index dr_requests_pending_uk on dr_requests (
  case when status = 'PENDING' then dataset_id end,
  case when status = 'PENDING' then requester end
);
