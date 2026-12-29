create or replace package user_api as

  -- Who a user is and what they can do.

  -- Returns null if the user is not set up in this app
  function role_of (
    p_user  in varchar2
  ) return dr_users.role%type;

  function is_approver_for (
    p_user           in varchar2,
    p_department_id  in dr_departments.department_id%type
  ) return boolean;

  -- Only admins can add or change users
  procedure add_user (
    p_username       in dr_users.username%type,
    p_full_name      in dr_users.full_name%type,
    p_department_id  in dr_users.department_id%type,
    p_role           in dr_users.role%type,
    p_user           in varchar2
  );

  procedure change_user (
    p_username       in dr_users.username%type,
    p_full_name      in dr_users.full_name%type,
    p_department_id  in dr_users.department_id%type,
    p_role           in dr_users.role%type,
    p_user           in varchar2
  );

  -- Stops with an error if the user is not an admin
  procedure check_admin (
    p_user  in varchar2
  );

end user_api;
/
