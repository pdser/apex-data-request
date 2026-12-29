# Data Requests

A small Oracle APEX app for sharing data between teams. You search for a dataset, ask for it, and the department that owns it approves or returns your request.

I built it to learn how an APEX project is run from start to finish: design, issues, branches, tests, review and release. All names and data are made up.

## What you can do in v1.1

**Everyone**
- Search the published datasets and ask for one
- See what happened to your requests, step by step
- Change a returned request and send it again

**Approvers**
- Add datasets for your department and send them for review
- Approve or return requests for them

**Admins**
- Check a dataset before it goes live
- Give people a department and a role

## How it is built

| Folder | What is in it |
| --- | --- |
| `db/changes` | Tables and demo data. New changes go in new files |
| `db/packages` | The rules: `request_api`, `dataset_api` and `user_api`. `app_errors` makes error messages readable |
| `db/tests` | Tests for those rules |
| `app` | The APEX app in APEXlang, one file per page |
| `docs` | [Design](docs/design.md) and data model |

The pages don't change data directly. They call the packages, so the rules are the same everywhere. Hiding a menu item is not enough on its own, so the packages check the role too.

## Install

You need Oracle APEX 26.2.

1. Run `install.sql` in SQLcl. In the APEX SQL Workshop, run the files it lists, in the same order.
2. Zip what is inside the `app` folder.
3. In App Builder, choose **Import** and pick the zip. Let APEX give it a new application ID.
4. Run the files in `db/tests`. Every line should say PASS. They need the demo data.

The demo users are below. Create them in your workspace to try the app.

| User | Role | Department |
| --- | --- | --- |
| `JANE@EXAMPLE.COM` | Admin | |
| `CLARA@EXAMPLE.COM` | Approver | People and Learning |
| `SOPHIE@EXAMPLE.COM` | Approver | Facilities |
| `JOHN@EXAMPLE.COM` | Approver | Operations |
| `MATT@EXAMPLE.COM` | Approver | Finance |
| `ROBIN@EXAMPLE.COM` | Requester | Operations |

If you leave out the demo data, add your departments and your first admin with SQL. After that, use the Users page.

## Upgrade from v1.0

1. Take a backup.
2. Run `upgrade_v1_1.sql`. It moves your data into the new tables.
3. Import the new app over the old one, with the same application ID.

The v1.0 pages stop working after step 2, so do both in one go. Then check the Users page. Dataset owners are now approvers, and each has the department of their first dataset.

## What is next

v1.2 adds a report of who shared what with whom, and until when.
