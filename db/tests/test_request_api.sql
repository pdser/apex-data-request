-- Tests the rules in request_api. Prints PASS or FAIL.
-- Needs the demo data and demo users. Rolls back at the end.
declare
  c_user       constant varchar2(100) := 'JOHN@EXAMPLE.COM';
  c_owner      constant varchar2(100) := 'CLARA@EXAMPLE.COM';
  c_other      constant varchar2(100) := 'SOPHIE@EXAMPLE.COM';
  l_published  number;
  l_own        number;
  l_draft      number;
  l_id         number;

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

  -- Approves or returns a request. Should fail with error p_code
  procedure expect_decision_error (
    p_name        in varchar2,
    p_code        in number,
    p_action      in varchar2,
    p_request_id  in number,
    p_user        in varchar2,
    p_until       in date     default sysdate + 30,
    p_reason      in varchar2 default 'Please add more detail'
  ) is
  begin
    if p_action = 'APPROVE' then
      request_api.approve_request(p_request_id, p_user, p_until);
    else
      request_api.return_request(p_request_id, p_user, p_reason);
    end if;
    check_true(p_name || ' (no error)', false);
  exception
    when others then
      check_true(p_name, sqlcode = p_code);
  end expect_decision_error;

  function status_of (p_request_id in number) return varchar2 is
    l_value  dr_requests.status%type;
  begin
    select status into l_value from dr_requests where request_id = p_request_id;
    return l_value;
  end status_of;
begin
  savepoint before_tests;

  select dataset_id into l_published from dr_datasets where title = 'Staff training completions';
  select dataset_id into l_own       from dr_datasets where title = 'Public holiday calendar';
  select dataset_id into l_draft     from dr_datasets where title = 'Fleet vehicle usage';

  expect_error('Needs a purpose',              -20001, l_published, p_purpose => ' ');
  expect_error('End date must be after today', -20002, l_published, p_until   => sysdate);
  expect_error('Dataset must exist',           -20003, -1);
  expect_error('Dataset must be published',    -20004, l_draft);

  request_api.submit_request(l_published, c_user, 'Monthly report', sysdate + 30, l_id);
  check_true('New request is pending', status_of(l_id) = 'PENDING');

  expect_error('Only one open request',        -20005, l_published);

  -- Approve and return
  expect_decision_error('Request must exist',                 -20014, 'APPROVE', -1,   c_owner);
  expect_decision_error('Only the right department can approve',         -20011, 'APPROVE', l_id, c_other);
  expect_decision_error('Only the right department can return',          -20011, 'RETURN',  l_id, c_other);
  expect_decision_error('Approval needs a date after today',  -20002, 'APPROVE', l_id, c_owner, p_until  => sysdate);
  expect_decision_error('Return needs a reason',              -20013, 'RETURN',  l_id, c_owner, p_reason => ' ');

  request_api.approve_request(l_id, c_owner, sysdate + 30);
  check_true('Approver can approve', status_of(l_id) = 'APPROVED');
  expect_decision_error('Closed request can''t change',       -20010, 'RETURN',  l_id, c_owner);

  request_api.submit_request(l_published, c_user, 'Second report', sysdate + 30, l_id);
  request_api.return_request(l_id, c_owner, 'Please say which teams you need');
  check_true('Approver can return', status_of(l_id) = 'RETURNED');

  -- John approves for Operations, which owns the holiday calendar
  request_api.submit_request(l_own, c_user, 'Roster planning', sysdate + 30, l_id);
  expect_decision_error('Can''t approve your own request',    -20012, 'APPROVE', l_id, c_user);

  rollback to before_tests;
end;
/
