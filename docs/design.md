# Design

In many offices, people share data by email or on a USB drive. Nobody can say later who has what. This app moves that online. You search for data, ask for it, and the owner says yes or no.

All names and data here are made up.

## Requirements

| Requirement | Release |
| --- | --- |
| People can find out what data other departments have | v1.0 |
| They can ask for it online, and see what happened to their request | v1.0 |
| Whoever looks after the data decides who can use it | v1.0. By department from v1.1 |
| Someone checks a dataset before others can see it | v1.1 |
| A returned request can be fixed and sent again | v1.1 |
| There is a record of who did what | v1.1 |
| An admin can see who is using what, and until when | v1.2 |
| Other systems can read the data | v1.2 |

## What it does not do

It does not store or clean the data itself. It only tracks what exists, who asked for it and who said yes. There are no emails, no single sign-on and only one approval step.

## Releases

| Release | What you can do |
| --- | --- |
| v1.0 | Add a dataset and publish it yourself, search, ask for it, approve or return, see the result |
| v1.1 | An admin checks a dataset before it goes live. Departments and roles, resubmit, history |
| v1.2 | A report of who shared what, with whom and until when. Two read-only APIs |

I want the whole flow working first, even if each step is basic. After that I add to it.

- **Why roles come second.** In v1.0 each dataset has one named owner. That is enough to test the flow, but it breaks when someone changes jobs. So v1.1 moves the decision to a department.
- **Why the report comes last.** It is only useful once departments and approvals are right.

## How each release is built

1. Write the issues and update this page
2. Write the change script and run it in development
3. Write the packages and test the rules
4. Build the pages on top of the packages
5. Open a pull request, check it and merge it
6. Tag the release

## Rules in v1.0

- The owner publishes their own dataset. Nobody checks it first
- You can only ask for a published dataset
- You can't have two open requests for the same dataset
- You can't approve your own request
- Returning a request needs a reason
- Approving a request needs an end date

## Tables in v1.0

One dataset can have many requests.

```mermaid
erDiagram
  DR_DATASETS ||--o{ DR_REQUESTS : has
  DR_DATASETS {
    number dataset_id PK
    varchar2 title
    varchar2 description
    varchar2 department
    varchar2 owner_user
    varchar2 status "DRAFT or PUBLISHED"
    date created_on
  }
  DR_REQUESTS {
    number request_id PK
    number dataset_id FK
    varchar2 requester
    varchar2 purpose
    date requested_until
    varchar2 status "PENDING, APPROVED or RETURNED"
    varchar2 decided_by
    date decided_on
    varchar2 return_reason
    date approved_until
    date created_on
  }
```

Department and owner are plain text in v1.0. They get their own tables in v1.1.

## Roles in v1.1

| Role | What they do |
| --- | --- |
| Requester | Search for data and ask for it |
| Approver | Look after the datasets of their department, and decide on requests for them |
| Admin | Check datasets before they go live, and set up users |

A user has one role and one department. Approvers and admins can ask for data too.

## Rules in v1.1

- You can only add datasets for your own department, and only decide on requests for them
- The approver sends a dataset for review, and an admin publishes it. If it is not ready, the admin sends it back and says why
- You can only edit a draft. To change a live dataset, move it back to draft first
- You can't move it back while someone is waiting for an answer
- If your request is returned, you can change it and send it again
- Every step of a request is logged

## Tables in v1.1

```mermaid
erDiagram
  DR_DEPARTMENTS ||--o{ DR_USERS : has
  DR_DEPARTMENTS ||--o{ DR_DATASETS : owns
  DR_USERS ||--o{ DR_REQUESTS : sends
  DR_DATASETS ||--o{ DR_REQUESTS : has
  DR_REQUESTS ||--o{ DR_REQUEST_LOG : has
  DR_DEPARTMENTS {
    number department_id PK
    varchar2 name
  }
  DR_USERS {
    varchar2 username PK
    varchar2 full_name
    number department_id FK
    varchar2 role "REQUESTER, APPROVER or ADMIN"
  }
  DR_DATASETS {
    number dataset_id PK
    varchar2 title
    varchar2 description
    number department_id FK
    varchar2 status "DRAFT, IN_REVIEW or PUBLISHED"
    varchar2 review_note
    varchar2 published_by FK
    date published_on
    date created_on
  }
  DR_REQUESTS {
    number request_id PK
    number dataset_id FK
    varchar2 requester FK
    varchar2 purpose
    date requested_until
    varchar2 status "PENDING, APPROVED or RETURNED"
    varchar2 decided_by FK
    date decided_on
    varchar2 return_reason
    date approved_until
    date created_on
  }
  DR_REQUEST_LOG {
    number log_id PK
    number request_id FK
    varchar2 action_code "SUBMITTED, APPROVED, RETURNED or RESUBMITTED"
    varchar2 actor FK
    varchar2 note
    date created_on
  }
```

## Moving from v1.0 to v1.1

I add the new columns first, move the data, change the pages, and drop the old columns last. The app keeps working at every step.

v1.0 let one person own data in two departments. In v1.1 a user has one department, so they keep the department of their first dataset. The other department needs a new approver.

## Rules in v1.2

- Only an admin can see the sharing report
- Once the end date has passed, the report shows the access as expired
- Adding a user must not overwrite someone who is already there
- The APIs only read data. In production, you need permission to see who is using what

## Report in v1.2

No new tables. `DR_SHARING_REPORT_V` is a view with one row for each approved request. It compares `approved_until` with today to work out if the access is still active.

```mermaid
erDiagram
  DR_REQUESTS ||--o| DR_SHARING_REPORT_V : "shown once approved"
  DR_SHARING_REPORT_V {
    number request_id
    varchar2 dataset_title
    varchar2 owner_department
    varchar2 requester
    varchar2 requester_department
    varchar2 purpose
    varchar2 approver
    date approved_on
    date approved_until
    varchar2 access_status "Active or Expired"
  }
```

## APIs in v1.2

Other systems can read the data through ORDS and get JSON back.

| Endpoint | What you get | Access |
| --- | --- | --- |
| `GET /catalogue/datasets` | Title, description and department of each published dataset | Open |
| `GET /sharing/active` | Who is using which dataset, and until when | Open in the demo. OAuth2 in production |

The catalogue is there to be searched, so it is always open. Who uses what is more sensitive. In production the caller needs a token, and ORDS handles that. The demo leaves it open so people can click the link and see the result. All demo data is made up.

The OAuth2 setup is in its own script, `db/ords/protect_sharing_api.sql`. Client secrets never go in this repo.
