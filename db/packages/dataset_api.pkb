create or replace package body dataset_api as

  -- Locks the dataset, so two people can't change it at the same time
  function lock_dataset (
    p_dataset_id  in dr_datasets.dataset_id%type
  ) return dr_datasets%rowtype is
    l_dataset  dr_datasets%rowtype;
  begin
    select *
    into   l_dataset
    from   dr_datasets
    where  dataset_id = p_dataset_id
    for update;

    return l_dataset;
  exception
    when no_data_found then
      raise_application_error(-20003, 'We can''t find this dataset.');
  end lock_dataset;


  procedure check_approver (
    p_dataset  in dr_datasets%rowtype,
    p_user     in varchar2
  ) is
  begin
    if not user_api.is_approver_for(p_user, p_dataset.department_id) then
      raise_application_error(-20011, 'Only an approver in the department that owns this dataset can do this.');
    end if;
  end check_approver;


  procedure check_status (
    p_dataset  in dr_datasets%rowtype,
    p_status   in dr_datasets.status%type
  ) is
  begin
    if p_dataset.status <> p_status then
      raise_application_error(-20021, 'This dataset has moved on. Refresh the page and try again.');
    end if;
  end check_status;


  procedure save_dataset (
    p_dataset_id   in out dr_datasets.dataset_id%type,
    p_title        in     dr_datasets.title%type,
    p_description  in     dr_datasets.description%type,
    p_user         in     varchar2
  ) is
    l_dataset        dr_datasets%rowtype;
    l_department_id  dr_users.department_id%type;
  begin
    if p_dataset_id is null then
      begin
        select department_id
        into   l_department_id
        from   dr_users
        where  username = upper(p_user)
        and    role     = 'APPROVER';
      exception
        when no_data_found then
          raise_application_error(-20022, 'Only approvers can add datasets.');
      end;

      insert into dr_datasets (title, description, department_id)
      values (trim(p_title), trim(p_description), l_department_id)
      returning dataset_id into p_dataset_id;
    else
      l_dataset := lock_dataset(p_dataset_id);
      check_approver(l_dataset, p_user);

      if l_dataset.status <> 'DRAFT' then
        raise_application_error(-20023, 'You can only change a draft.');
      end if;

      update dr_datasets
      set    title       = trim(p_title),
             description = trim(p_description)
      where  dataset_id = p_dataset_id;
    end if;
  end save_dataset;


  procedure send_for_review (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2
  ) is
    l_dataset  dr_datasets%rowtype := lock_dataset(p_dataset_id);
  begin
    check_approver(l_dataset, p_user);
    check_status(l_dataset, 'DRAFT');

    update dr_datasets
    set    status      = 'IN_REVIEW',
           review_note = null
    where  dataset_id = p_dataset_id;
  end send_for_review;


  procedure publish (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2
  ) is
    l_dataset  dr_datasets%rowtype;
  begin
    user_api.check_admin(p_user);
    l_dataset := lock_dataset(p_dataset_id);
    check_status(l_dataset, 'IN_REVIEW');

    update dr_datasets
    set    status       = 'PUBLISHED',
           published_by = upper(p_user),
           published_on = sysdate
    where  dataset_id = p_dataset_id;
  end publish;


  procedure send_back (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2,
    p_note        in dr_datasets.review_note%type
  ) is
    l_dataset  dr_datasets%rowtype;
  begin
    user_api.check_admin(p_user);
    l_dataset := lock_dataset(p_dataset_id);
    check_status(l_dataset, 'IN_REVIEW');

    if trim(p_note) is null then
      raise_application_error(-20024, 'Say what needs to change.');
    end if;

    update dr_datasets
    set    status      = 'DRAFT',
           review_note = trim(p_note)
    where  dataset_id = p_dataset_id;
  end send_back;


  procedure back_to_draft (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2
  ) is
    l_dataset  dr_datasets%rowtype := lock_dataset(p_dataset_id);
    l_pending  pls_integer;
  begin
    check_approver(l_dataset, p_user);

    if l_dataset.status = 'DRAFT' then
      raise_application_error(-20021, 'This dataset has moved on. Refresh the page and try again.');
    end if;

    select count(*)
    into   l_pending
    from   dr_requests
    where  dataset_id = p_dataset_id
    and    status     = 'PENDING';

    if l_pending > 0 then
      raise_application_error(-20025, 'Someone is waiting for an answer. Decide on the open requests first.');
    end if;

    update dr_datasets
    set    status       = 'DRAFT',
           published_by = null,
           published_on = null
    where  dataset_id = p_dataset_id;
  end back_to_draft;

end dataset_api;
/
