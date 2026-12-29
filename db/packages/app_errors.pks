create or replace package app_errors as

  -- The app calls this when something goes wrong.
  -- It turns database errors into messages people can read.
  function handle (
    p_error  in apex_error.t_error
  ) return apex_error.t_error_result;

end app_errors;
/
