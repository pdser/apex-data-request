create or replace package request_api as

  -- Rules for data requests. Pages call this package.
  -- They don't change dr_requests directly.

  procedure submit_request (
    p_dataset_id       in  dr_requests.dataset_id%type,
    p_user             in  varchar2,
    p_purpose          in  dr_requests.purpose%type,
    p_requested_until  in  date,
    p_request_id       out dr_requests.request_id%type
  );

  procedure approve_request (
    p_request_id      in dr_requests.request_id%type,
    p_user            in varchar2,
    p_approved_until  in date
  );

  procedure return_request (
    p_request_id  in dr_requests.request_id%type,
    p_user        in varchar2,
    p_reason      in dr_requests.return_reason%type
  );

  -- Changes a returned request and sends it again
  procedure resubmit_request (
    p_request_id       in dr_requests.request_id%type,
    p_user             in varchar2,
    p_purpose          in dr_requests.purpose%type,
    p_requested_until  in date
  );

end request_api;
/
