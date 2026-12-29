-- Tests the v1.1 rules: roles, review, resubmit and the log. Prints PASS or FAIL.
-- Needs the demo data and demo users. Rolls back at the end.
declare
  c_jane   constant varchar2(100) := 'JANE@EXAMPLE.COM';    -- admin
  c_clara  constant varchar2(100) := 'CLARA@EXAMPLE.COM';   -- approver, People and Learning
  c_matt   constant varchar2(100) := 'MATT@EXAMPLE.COM';    -- approver, Finance
  c_robin  constant varchar2(100) := 'ROBIN@EXAMPLE.COM';   -- requester
  l_dataset  number;
  l_request  number;
  l_text     varchar2(4000);

  procedure check_true (p_name in varchar2, p_ok in boolean) is
  begin
    dbms_output.put_line(case when p_ok then 'PASS  ' else 'FAIL  ' end || p_name);
  end check_true;

  -- Runs a step that should fail with error p_code
  procedure expect_error (p_name in varchar2, p_code in number, p_step in varchar2, p_user in varchar2) is
    l_new  number;
  begin
    case p_step
      when 'ADD'         then dataset_api.save_dataset(l_new, 'Another test', 'Test', p_user);
      when 'EDIT'        then dataset_api.save_dataset(l_dataset, 'New title', 'Test', p_user);
      when 'SEND'        then dataset_api.send_for_review(l_dataset, p_user);
      when 'PUBLISH'     then dataset_api.publish(l_dataset, p_user);
      when 'SEND BACK'   then dataset_api.send_back(l_dataset, p_user, ' ');
      when 'TAKE BACK'   then dataset_api.back_to_draft(l_dataset, p_user);
      when 'ASK'         then request_api.submit_request(l_dataset, p_user, 'Test', sysdate + 30, l_new);
      when 'APPROVE'     then request_api.approve_request(l_request, p_user, sysdate + 30);
      when 'ASK AGAIN'   then request_api.resubmit_request(l_request, p_user, 'More detail', sysdate + 30);
      when 'SAVE USER'   then user_api.save_user('NEW@EXAMPLE.COM', 'New', null, 'REQUESTER', p_user);
      when 'NO DEPT'     then user_api.save_user('NEW@EXAMPLE.COM', 'New', null, 'APPROVER', p_user);
      when 'DROP ADMIN'  then user_api.save_user(p_user, 'Me', null, 'REQUESTER', p_user);
    end case;
    check_true(p_name || ' (no error)', false);
  exception
    when others then
      check_true(p_name || case when sqlcode <> p_code then ' ' || sqlerrm end, sqlcode = p_code);
  end expect_error;

  function dataset_status return varchar2 is
    l_value  dr_datasets.status%type;
  begin
    select status into l_value from dr_datasets where dataset_id = l_dataset;
    return l_value;
  end dataset_status;
begin
  savepoint before_tests;

  -- Adding a dataset
  expect_error('A requester can''t add a dataset',       -20022, 'ADD', c_robin);
  dataset_api.save_dataset(l_dataset, 'Test dataset', 'Test', c_clara);
  select d.name into l_text
  from   dr_datasets s join dr_departments d on d.department_id = s.department_id
  where  s.dataset_id = l_dataset;
  check_true('It goes to the approver''s department',    l_text = 'People and Learning');
  check_true('It starts as a draft',                     dataset_status = 'DRAFT');
  expect_error('Another department can''t change it',    -20011, 'EDIT', c_matt);
  expect_error('You can''t publish a draft',             -20021, 'PUBLISH', c_jane);

  -- Review
  dataset_api.send_for_review(l_dataset, c_clara);
  check_true('It can be sent for review',                dataset_status = 'IN_REVIEW');
  expect_error('You can''t change it in review',         -20023, 'EDIT', c_clara);
  expect_error('You can''t ask for it in review',        -20004, 'ASK', c_robin);
  expect_error('An approver can''t publish',             -20016, 'PUBLISH', c_clara);
  expect_error('Sending it back needs a note',           -20024, 'SEND BACK', c_jane);
  dataset_api.send_back(l_dataset, c_jane, 'Say which years it covers');
  check_true('An admin can send it back',                dataset_status = 'DRAFT');
  dataset_api.send_for_review(l_dataset, c_clara);
  dataset_api.publish(l_dataset, c_jane);
  check_true('An admin can publish',                     dataset_status = 'PUBLISHED');

  -- Requests
  expect_error('Unknown users can''t ask',               -20015, 'ASK', 'NOBODY@EXAMPLE.COM');
  request_api.submit_request(l_dataset, c_robin, 'Test', sysdate + 30, l_request);
  expect_error('Another department can''t approve',      -20011, 'APPROVE', c_matt);
  expect_error('An admin can''t approve',                -20011, 'APPROVE', c_jane);
  expect_error('You can''t take it back with open requests', -20025, 'TAKE BACK', c_clara);
  expect_error('You can''t resend an open request',      -20019, 'ASK AGAIN', c_robin);
  request_api.return_request(l_request, c_clara, 'Which sites?');
  expect_error('You can''t resend someone else''s request', -20014, 'ASK AGAIN', c_matt);
  request_api.resubmit_request(l_request, c_robin, 'Test for two sites', sysdate + 30);
  request_api.approve_request(l_request, c_clara, sysdate + 30);
  select listagg(action_code, ' ') within group (order by log_id) into l_text
  from   dr_request_log where request_id = l_request;
  check_true('Every step is logged',                     l_text = 'SUBMITTED RETURNED RESUBMITTED APPROVED');
  select max(note) into l_text
  from   dr_request_log where request_id = l_request and action_code = 'RETURNED';
  check_true('The old reason stays in the log',          l_text = 'Which sites?');
  dataset_api.back_to_draft(l_dataset, c_clara);
  check_true('It can go back to draft',                  dataset_status = 'DRAFT');

  -- Users
  expect_error('Only an admin can save users',           -20016, 'SAVE USER', c_clara);
  expect_error('An approver needs a department',         -20018, 'NO DEPT', c_jane);
  expect_error('You can''t drop your own admin role',    -20017, 'DROP ADMIN', c_jane);

  rollback to before_tests;
end;
/
