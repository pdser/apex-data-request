-- v1.1  Fictional demo users. Do not run in production.
-- John, Clara and Sophie already came over from v1.0 as approvers.

merge into dr_users u
using (
  select 'JANE@EXAMPLE.COM' as username, 'Jane' as full_name, null as department, 'ADMIN' as role from dual
  union all
  select 'MATT@EXAMPLE.COM', 'Matt', 'Finance', 'APPROVER' from dual
  union all
  select 'ROBIN@EXAMPLE.COM', 'Robin', 'Operations', 'REQUESTER' from dual
) n
on (u.username = n.username)
when matched then update
  set u.full_name     = n.full_name,
      u.department_id = (select department_id from dr_departments where name = n.department),
      u.role          = n.role
when not matched then insert (username, full_name, department_id, role)
  values (n.username, n.full_name, (select department_id from dr_departments where name = n.department), n.role);

commit;
