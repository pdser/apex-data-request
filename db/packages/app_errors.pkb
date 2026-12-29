create or replace package body app_errors as

  function handle (
    p_error  in apex_error.t_error
  ) return apex_error.t_error_result is
    l_result  apex_error.t_error_result;
  begin
    l_result := apex_error.init_error_result(p_error => p_error);

    if p_error.ora_sqlcode between -20999 and -20000 then
      -- Our own rules. Show the message without the ORA number
      l_result.message         := apex_error.get_first_ora_error_text(p_error => p_error);
      l_result.additional_info := null;

    elsif p_error.ora_sqlcode = -1
    and   apex_error.extract_constraint_name(p_error => p_error) like '%DR_DATASETS_TITLE_UK' then
      l_result.message         := 'There is already a dataset with this title.';
      l_result.additional_info := null;
    end if;

    return l_result;
  end handle;

end app_errors;
/
