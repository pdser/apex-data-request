-- v1.0  Fictional demo data. Do not run in production.

insert into dr_datasets (title, description, department, owner_user, status)
values ('Staff training completions', 'Courses completed by staff, with completion and expiry dates.', 'People and Learning', 'CLARA@EXAMPLE.COM', 'PUBLISHED');

insert into dr_datasets (title, description, department, owner_user, status)
values ('Site maintenance jobs', 'Maintenance jobs by site, with priority, status and cost.', 'Facilities', 'SOPHIE@EXAMPLE.COM', 'PUBLISHED');

insert into dr_datasets (title, description, department, owner_user, status)
values ('Monthly spend by cost centre', 'Monthly totals by cost centre and spend category.', 'Finance', 'CLARA@EXAMPLE.COM', 'PUBLISHED');

insert into dr_datasets (title, description, department, owner_user, status)
values ('Public holiday calendar', 'National and regional public holidays.', 'Operations', 'JOHN@EXAMPLE.COM', 'PUBLISHED');

insert into dr_datasets (title, description, department, owner_user, status)
values ('Fleet vehicle usage', 'Trips and distance by vehicle. Still being checked.', 'Facilities', 'SOPHIE@EXAMPLE.COM', 'DRAFT');

commit;
