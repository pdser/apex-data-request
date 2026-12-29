create or replace package body request_api as

  procedure add_log (
    p_request_id   in dr_request_log.request_id%type,
    p_action_code  in dr_request_log.action_code%type,
    p_user         in varchar2,
    p_note         in dr_request_log.note%type default null
  ) is
  begin
    insert into dr_request_log (request_id, action_code, actor, note)
    values (p_request_id, p_action_code, upper(p_user), p_note);
  end add_log;


  -- Checks what the requester typed in
  procedure check_input (
    p_purpose          in dr_requests.purpose%type,
    p_requested_until  in date
  ) is
  begin
    if trim(p_purpose) is null then
      raise_application_error(-20001, 'Tell us why you need this data.');
    end if;

    if p_requested_until is null or trunc(p_requested_until) <= trunc(sysdate) then
      raise_application_error(-20002, 'The end date must be after today.');
    end if;
  end check_input;


  procedure check_published (
    p_dataset_id  in dr_datasets.dataset_id%type
  ) is
    l_status  dr_datasets.status%type;
  begin
    -- The lock stops the dataset from being taken back while we save
    select status
    into   l_status
    from   dr_datasets
    where  dataset_id = p_dataset_id
    for update;

    if l_status <> 'PUBLISHED' then
      raise_application_error(-20004, 'You can''t ask for this dataset right now.');
    end if;
  exception
    when no_data_found then
      raise_application_error(-20003, 'We can''t find this dataset.');
  end check_published;


  -- Locks the request and checks that this user can decide on it.
  -- The lock stops two people from deciding at the same time.
  procedure check_can_decide (
    p_request_id  in dr_requests.request_id%type,
    p_user        in varchar2
  ) is
    l_requester      dr_requests.requester%type;
    l_status         dr_requests.status%type;
    l_department_id  dr_datasets.department_id%type;
  begin
    select r.requester, r.status, d.department_id
    into   l_requester, l_status, l_department_id
    from   dr_requests r
    join   dr_datasets d on d.dataset_id = r.dataset_id
    where  r.request_id = p_request_id
    for update of r.status;

    if l_status <> 'PENDING' then
      raise_application_error(-20010, 'This request is already closed.');
    end if;

    if not user_api.is_approver_for(p_user, l_department_id) then
      raise_application_error(-20011, 'Only an approver in the department that owns this dataset can do this.');
    end if;

    if upper(p_user) = l_requester then
      raise_application_error(-20012, 'You can''t decide on your own request.');
    end if;
  exception
    when no_data_found then
      raise_application_error(-20014, 'We can''t find this request.');
  end check_can_decide;


  procedure submit_request (
    p_dataset_id       in  dr_requests.dataset_id%type,
    p_user             in  varchar2,
    p_purpose          in  dr_requests.purpose%type,
    p_requested_until  in  date,
    p_request_id       out dr_requests.request_id%type
  ) is
  begin
    if user_api.role_of(p_user) is null then
      raise_application_error(-20015, 'You are not set up in this app yet. Ask an admin to add you.');
    end if;

    check_input(p_purpose, p_requested_until);
    check_published(p_dataset_id);

    insert into dr_requests (dataset_id, requester, purpose, requested_until)
    values (p_dataset_id, upper(p_user), trim(p_purpose), trunc(p_requested_until))
    returning request_id into p_request_id;

    add_log(p_request_id, 'SUBMITTED', p_user);
  exception
    -- The unique index dr_requests_pending_uk stops a second open request
    when dup_val_on_index then
      raise_application_error(-20005, 'You already have an open request for this dataset.');
  end submit_request;


  procedure approve_request (
    p_request_id      in dr_requests.request_id%type,
    p_user            in varchar2,
    p_approved_until  in date
  ) is
  begin
    check_can_decide(p_request_id, p_user);

    if p_approved_until is null or trunc(p_approved_until) <= trunc(sysdate) then
      raise_application_error(-20002, 'The end date must be after today.');
    end if;

    update dr_requests
    set    status         = 'APPROVED',
           decided_by     = upper(p_user),
           decided_on     = sysdate,
           approved_until = trunc(p_approved_until)
    where  request_id = p_request_id;

    add_log(p_request_id, 'APPROVED', p_user);
  end approve_request;


  procedure return_request (
    p_request_id  in dr_requests.request_id%type,
    p_user        in varchar2,
    p_reason      in dr_requests.return_reason%type
  ) is
  begin
    check_can_decide(p_request_id, p_user);

    if trim(p_reason) is null then
      raise_application_error(-20013, 'Tell the requester why you are returning this.');
    end if;

    update dr_requests
    set    status        = 'RETURNED',
           decided_by    = upper(p_user),
           decided_on    = sysdate,
           return_reason = trim(p_reason)
    where  request_id = p_request_id;

    add_log(p_request_id, 'RETURNED', p_user, trim(p_reason));
  end return_request;


  procedure resubmit_request (
    p_request_id       in dr_requests.request_id%type,
    p_user             in varchar2,
    p_purpose          in dr_requests.purpose%type,
    p_requested_until  in date
  ) is
    l_request  dr_requests%rowtype;
  begin
    begin
      select *
      into   l_request
      from   dr_requests
      where  request_id = p_request_id
      and    requester  = upper(p_user)
      for update;
    exception
      when no_data_found then
        raise_application_error(-20014, 'We can''t find this request.');
    end;

    if l_request.status <> 'RETURNED' then
      raise_application_error(-20019, 'You can only send a returned request again.');
    end if;

    check_input(p_purpose, p_requested_until);
    check_published(l_request.dataset_id);

    -- The old reason stays in the log
    update dr_requests
    set    status          = 'PENDING',
           purpose         = trim(p_purpose),
           requested_until = trunc(p_requested_until),
           decided_by      = null,
           decided_on      = null,
           return_reason   = null
    where  request_id = p_request_id;

    add_log(p_request_id, 'RESUBMITTED', p_user);
  exception
    when dup_val_on_index then
      raise_application_error(-20005, 'You already have an open request for this dataset.');
  end resubmit_request;

end request_api;
/
