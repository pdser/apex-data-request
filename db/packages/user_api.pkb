create or replace package body user_api as

  function role_of (
    p_user  in varchar2
  ) return dr_users.role%type is
    l_role  dr_users.role%type;
  begin
    select role
    into   l_role
    from   dr_users
    where  username = upper(p_user);

    return l_role;
  exception
    when no_data_found then
      return null;
  end role_of;


  function is_approver_for (
    p_user           in varchar2,
    p_department_id  in dr_departments.department_id%type
  ) return boolean is
    l_count  pls_integer;
  begin
    select count(*)
    into   l_count
    from   dr_users
    where  username      = upper(p_user)
    and    role          = 'APPROVER'
    and    department_id = p_department_id;

    return l_count > 0;
  end is_approver_for;


  procedure check_admin (
    p_user  in varchar2
  ) is
  begin
    if nvl(role_of(p_user), 'NONE') <> 'ADMIN' then
      raise_application_error(-20016, 'Only an admin can do this.');
    end if;
  end check_admin;


  procedure save_user (
    p_username       in dr_users.username%type,
    p_full_name      in dr_users.full_name%type,
    p_department_id  in dr_users.department_id%type,
    p_role           in dr_users.role%type,
    p_user           in varchar2
  ) is
    l_username  dr_users.username%type := upper(trim(p_username));
  begin
    check_admin(p_user);

    -- Otherwise the last admin could lock everyone out
    if l_username = upper(p_user) and p_role <> 'ADMIN' then
      raise_application_error(-20017, 'You can''t remove your own admin role.');
    end if;

    if p_role = 'APPROVER' and p_department_id is null then
      raise_application_error(-20018, 'An approver needs a department.');
    end if;

    update dr_users
    set    full_name     = trim(p_full_name),
           department_id = p_department_id,
           role          = p_role
    where  username = l_username;

    if sql%rowcount = 0 then
      insert into dr_users (username, full_name, department_id, role)
      values (l_username, trim(p_full_name), p_department_id, p_role);
    end if;
  end save_user;

end user_api;
/
