create or replace package body request_api as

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

end request_api;
/
