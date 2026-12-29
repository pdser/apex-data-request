# Data Requests

A small Oracle APEX app for sharing data between teams. You search for a dataset, ask for it, and the owner approves or returns your request.

I built it to learn how an APEX project is run from start to finish: design, issues, branches, tests, review and release. All names and data are made up.

## What you can do in v1.0

- Search the published datasets
- Ask for one, and say why and until when
- See what happened to your requests
- Approve or return requests for the data you own
- Add your own datasets, and publish them when they are ready

## How it is built

| Folder | What is in it |
| --- | --- |
| `db/changes` | Tables and demo data. New changes go in new files |
| `db/packages` | `request_api` holds the rules. `app_errors` makes error messages readable |
| `db/tests` | Tests for those rules |
| `app` | The APEX app in APEXlang, one file per page |
| `docs` | [Design](docs/design.md) and data model |

The pages don't change requests directly. They call `request_api`, so the rules are the same everywhere.

## Install

You need Oracle APEX 26.2.

1. Run `install.sql` in SQLcl. In the APEX SQL Workshop, run the files it lists, in the same order.
2. Zip what is inside the `app` folder.
3. In App Builder, choose **Import** and pick the zip. Let APEX give it a new application ID.
4. Run `db/tests/test_request_api.sql`. Every line should say PASS.

The demo data uses the users `JOHN@EXAMPLE.COM`, `CLARA@EXAMPLE.COM` and `SOPHIE@EXAMPLE.COM`. Create them in your workspace to try the app.

## What is next

v1.1 adds departments, roles and a request history. v1.2 adds a report of who shared what with whom.
