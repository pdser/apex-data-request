-- v1.2  Two read-only APIs. Run this in a schema that is enabled for ORDS.
--
--   GET .../data-requests/v1/catalogue/datasets   the published datasets
--   GET .../data-requests/v1/sharing/active       who is using what, and until when
--
-- Both are open after this script, so the demo is easy to try. All demo data is made up.
-- In production, run protect_sharing_api.sql as well.

declare
  c_module  constant varchar2(30) := 'data.requests.v1';
begin
  ords.define_module (
    p_module_name    => c_module,
    p_base_path      => '/data-requests/v1/',
    p_items_per_page => 25,
    p_status         => 'PUBLISHED',
    p_comments       => 'Read-only APIs for Data Requests'
  );

  ords.define_template (
    p_module_name => c_module,
    p_pattern     => 'catalogue/datasets'
  );

  ords.define_handler (
    p_module_name => c_module,
    p_pattern     => 'catalogue/datasets',
    p_method      => 'GET',
    p_source_type => ords.source_type_collection_feed,
    p_source      => q'~
      select d.title,
             d.description,
             p.name as department
      from   dr_datasets d
      join   dr_departments p on p.department_id = d.department_id
      where  d.status = 'PUBLISHED'
      order  by d.title
    ~'
  );

  ords.define_template (
    p_module_name => c_module,
    p_pattern     => 'sharing/active'
  );

  ords.define_handler (
    p_module_name => c_module,
    p_pattern     => 'sharing/active',
    p_method      => 'GET',
    p_source_type => ords.source_type_collection_feed,
    p_source      => q'~
      select dataset_title,
             owner_department,
             requester,
             requester_department,
             to_char(approved_until, 'YYYY-MM-DD') as approved_until
      from   dr_sharing_report_v
      where  access_status = 'Active'
      order  by dataset_title, requester
    ~'
  );

  commit;
end;
/
