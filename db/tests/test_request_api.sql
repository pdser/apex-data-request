-- Tests the rules in request_api. Prints PASS or FAIL.
-- Rolls back at the end, so it leaves no data behind.
declare
  c_user       constant varchar2(100) := 'JOHN@EXAMPLE.COM';
  l_published  number;
  l_draft      number;
  l_id         number;
  l_status     dr_requests.status%type;

  procedure check_true (p_name in varchar2, p_ok in boolean) is
  begin
    dbms_output.put_line(case when p_ok then 'PASS  ' else 'FAIL  ' end || p_name);
  end check_true;

  -- Submits a request that should fail with error p_code
  procedure expect_error (
    p_name        in varchar2,
    p_code        in number,
    p_dataset_id  in number,
    p_purpose     in varchar2 default 'Monthly report',
    p_until       in date     default sysdate + 30
  ) is
    l_new  number;
  begin
    request_api.submit_request(p_dataset_id, c_user, p_purpose, p_until, l_new);
    check_true(p_name || ' (no error)', false);
  exception
    when others then
      check_true(p_name, sqlcode = p_code);
  end expect_error;
begin
  savepoint before_tests;

  select dataset_id into l_published from dr_datasets where title = 'Staff training completions';
  select dataset_id into l_draft     from dr_datasets where title = 'Fleet vehicle usage';

  expect_error('Needs a purpose',              -20001, l_published, p_purpose => ' ');
  expect_error('End date must be after today', -20002, l_published, p_until   => sysdate);
  expect_error('Dataset must exist',           -20003, -1);
  expect_error('Dataset must be published',    -20004, l_draft);

  request_api.submit_request(l_published, c_user, 'Monthly report', sysdate + 30, l_id);
  select status into l_status from dr_requests where request_id = l_id;
  check_true('New request is pending', l_status = 'PENDING');

  expect_error('Only one open request',        -20005, l_published);

  rollback to before_tests;
end;
/
