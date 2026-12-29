create or replace package dataset_api as

  -- Rules for datasets. Draft -> In review -> Published.

  -- Leave p_dataset_id empty to add a dataset. It goes to the user's department.
  procedure save_dataset (
    p_dataset_id   in out dr_datasets.dataset_id%type,
    p_title        in     dr_datasets.title%type,
    p_description  in     dr_datasets.description%type,
    p_user         in     varchar2
  );

  procedure send_for_review (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2
  );

  -- For admins
  procedure publish (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2
  );

  -- For admins
  procedure send_back (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2,
    p_note        in dr_datasets.review_note%type
  );

  -- Takes a dataset out of review or out of the catalogue, so it can be changed
  procedure back_to_draft (
    p_dataset_id  in dr_datasets.dataset_id%type,
    p_user        in varchar2
  );

end dataset_api;
/
