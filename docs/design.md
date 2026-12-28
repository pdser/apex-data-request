# Design

In many offices, people share data by email or on a USB drive. Nobody can say later who has what. This app moves that online. You search for data, ask for it, and the owner says yes or no.

All names and data here are made up.

## What it does not do

It does not store or clean the data itself. It only tracks what exists, who asked for it and who said yes. There are no emails, no single sign-on and only one approval step.

## Releases

| Release | What you can do |
| --- | --- |
| v1.0 | Add a dataset, search, ask for it, approve or return, see the result |
| v1.1 | Departments and roles, a check before a dataset goes live, resubmit, history |
| v1.2 | A report of who shared what, with whom and until when |

I want the whole flow working first, even if each step is basic. After that I add to it.

## Rules in v1.0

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

Department and owner are plain text for now. They get their own tables in v1.1.
