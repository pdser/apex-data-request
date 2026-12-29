create or replace package body request_api as

  -- Locks the request and checks that this user can decide on it.
  -- The lock stops two people from deciding at the same time.
  procedure check_can_decide (
    p_request_id  in dr_requests.request_id%type,
    p_user        in varchar2
  ) is
    l_requester  dr_requests.requester%type;
    l_status     dr_requests.status%type;
    l_owner      dr_datasets.owner_user%type;
  begin
    select r.requester, r.status, d.owner_user
    into   l_requester, l_status, l_owner
    from   dr_requests r
    join   dr_datasets d on d.dataset_id = r.dataset_id
    where  r.request_id = p_request_id
    for update of r.status;

    if l_status <> 'PENDING' then
      raise_application_error(-20010, 'This request is already closed.');
    end if;

    if p_user is null or upper(p_user) <> l_owner then
      raise_application_error(-20011, 'Only the owner of the dataset can do this.');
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
    l_status  dr_datasets.status%type;
  begin
    if trim(p_purpose) is null then
      raise_application_error(-20001, 'Tell us why you need this data.');
    end if;

    if p_requested_until is null or trunc(p_requested_until) <= trunc(sysdate) then
      raise_application_error(-20002, 'The end date must be after today.');
    end if;

    begin
      select status
      into   l_status
      from   dr_datasets
      where  dataset_id = p_dataset_id;
    exception
      when no_data_found then
        raise_application_error(-20003, 'We can''t find this dataset.');
    end;

    if l_status <> 'PUBLISHED' then
      raise_application_error(-20004, 'You can''t ask for this dataset yet.');
    end if;

    insert into dr_requests (dataset_id, requester, purpose, requested_until)
    values (p_dataset_id, upper(p_user), trim(p_purpose), trunc(p_requested_until))
    returning request_id into p_request_id;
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
  end return_request;

end request_api;
/
