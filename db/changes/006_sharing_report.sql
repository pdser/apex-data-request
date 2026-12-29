-- v1.2  Who shared what, with whom and until when. One row for each approved request.

create or replace view dr_sharing_report_v as
select r.request_id,
       d.title          as dataset_title,
       od.name          as owner_department,
       u.full_name      as requester,
       ud.name          as requester_department,
       r.purpose,
       a.full_name      as approver,
       r.decided_on     as approved_on,
       r.approved_until,
       case
         when r.approved_until >= trunc(sysdate) then 'Active'
         else 'Expired'
       end              as access_status
from   dr_requests r
join   dr_datasets d     on d.dataset_id     = r.dataset_id
join   dr_departments od on od.department_id = d.department_id
join   dr_users u        on u.username       = r.requester
join   dr_users a        on a.username       = r.decided_by
-- Some users have no department
left   join dr_departments ud on ud.department_id = u.department_id
where  r.status = 'APPROVED';
