-- Tests the v1.2 rules: the sharing report and adding users. Prints PASS or FAIL.
-- Needs the demo data and demo users. Rolls back at the end.
declare
  c_jane   constant varchar2(100) := 'JANE@EXAMPLE.COM';    -- admin
  c_clara  constant varchar2(100) := 'CLARA@EXAMPLE.COM';   -- approver, People and Learning
  c_robin  constant varchar2(100) := 'ROBIN@EXAMPLE.COM';   -- requester, Operations
  l_dataset  number;
  l_request  number;
  l_row      dr_sharing_report_v%rowtype;
  l_count    number;
  l_name     dr_users.full_name%type;

  procedure check_true (p_name in varchar2, p_ok in boolean) is
  begin
    dbms_output.put_line(case when p_ok then 'PASS  ' else 'FAIL  ' end || p_name);
  end check_true;

  function rows_in_report return number is
    l_rows  number;
  begin
    select count(*) into l_rows from dr_sharing_report_v where request_id = l_request;
    return l_rows;
  end rows_in_report;
begin
  savepoint before_tests;

  -- A new dataset, so other requests don't get in the way
  dataset_api.save_dataset(l_dataset, 'Test dataset', 'Test', c_clara);
  dataset_api.send_for_review(l_dataset, c_clara);
  dataset_api.publish(l_dataset, c_jane);

  request_api.submit_request(l_dataset, c_robin, 'Test', sysdate + 30, l_request);
  check_true('An open request is not in the report', rows_in_report = 0);

  request_api.approve_request(l_request, c_clara, sysdate + 1);
  check_true('An approved request is in the report', rows_in_report = 1);

  select * into l_row from dr_sharing_report_v where request_id = l_request;
  check_true('It shows who shared it',      l_row.owner_department = 'People and Learning' and l_row.approver = 'Clara');
  check_true('It shows who uses it',        l_row.requester = 'Robin' and l_row.requester_department = 'Operations');
  check_true('It is active before the end date', l_row.access_status = 'Active');

  update dr_requests set approved_until = trunc(sysdate) where request_id = l_request;
  select access_status into l_row.access_status from dr_sharing_report_v where request_id = l_request;
  check_true('It is still active on the end date', l_row.access_status = 'Active');

  update dr_requests set approved_until = trunc(sysdate) - 1 where request_id = l_request;
  select access_status into l_row.access_status from dr_sharing_report_v where request_id = l_request;
  check_true('It is expired after the end date', l_row.access_status = 'Expired');

  -- A user with no department must not drop out of the report
  user_api.change_user(c_robin, 'Robin', null, 'REQUESTER', c_jane);
  check_true('A user without a department still shows', rows_in_report = 1);

  -- Adding users
  user_api.add_user('new@example.com', 'New', null, 'REQUESTER', c_jane);
  select count(*) into l_count from dr_users where username = 'NEW@EXAMPLE.COM';
  check_true('An admin can add a user', l_count = 1);

  begin
    user_api.add_user('clara@example.com', 'Someone else', null, 'REQUESTER', c_jane);
    check_true('You can''t add the same user twice (no error)', false);
  exception
    when others then
      check_true('You can''t add the same user twice', sqlcode = -20020);
  end;
  select full_name into l_name from dr_users where username = c_clara;
  check_true('The first user stays the same', l_name = 'Clara');

  begin
    user_api.change_user('nobody@example.com', 'Nobody', null, 'REQUESTER', c_jane);
    check_true('You can''t change a user who is not there (no error)', false);
  exception
    when others then
      check_true('You can''t change a user who is not there', sqlcode = -20026);
  end;

  rollback to before_tests;
end;
/
