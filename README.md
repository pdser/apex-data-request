# Data Requests

A small Oracle APEX app for sharing data between teams. You search for a dataset, ask for it, and the department that owns it approves or returns your request.

I built it to show how a small app grows, from the first requirements to a working release. All names and data are made up.

The [design notes](docs/design.md) are a good place to start. They show two things:

- **From requirements to release.** It starts with a business problem: people share data by email and USB drive. Then come the requirements, the rules, the data model and the build.
- **From basic to full.** v1.0 covers the basic flow. v1.1 adds roles, reviews and a history. v1.2 adds a report and APIs.

The issues, pull requests and releases show the rest of the SDLC.

## Try it in two minutes

Sign in as each person, in this order.

### Ask for data

1. **Robin** needs some data. Find *Monthly spend by cost centre*, click *Ask for this* and send the request.
2. **Matt** looks after Finance data. Open *Waiting for Me* and approve it.
3. **Jane** is the admin. Open *Sharing Report* to see who is using what.

### Share a new dataset

1. **Sophie** looks after Facilities data. Open *My Datasets*, add a dataset and send it for review.
2. **Jane** checks it. Open *Datasets to Check* and publish it.
3. **Robin** can now find it in *Datasets* and ask for it.

[Open the app](https://oracleapex.com/ords/r/correctiondemo/data-requests). The sign-in details are in my CV.

## What you can do in v1.2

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
- See who shared what, with whom and until when

**Other systems**
- Read the data through two APIs

## How it is built

| Folder | What is in it |
| --- | --- |
| `db/changes` | Tables and demo data. New changes go in new files |
| `db/packages` | The rules: `request_api`, `dataset_api` and `user_api`. `app_errors` makes error messages readable |
| `db/tests` | Tests for those rules |
| `db/ords` | The two APIs |
| `app` | The APEX app in APEXlang, one file per page |
| `docs` | [Design](docs/design.md) and data model |

The pages don't change data directly. They call the packages, so the rules are the same everywhere. Hiding a menu item is not enough on its own, so the packages check the role too.

## APIs

Both are read-only and return JSON. Click to try them:

| Endpoint | What you get |
| --- | --- |
| [`/catalogue/datasets`](https://oracleapex.com/ords/correctiondemo/data-requests/v1/catalogue/datasets) | The published datasets |
| [`/sharing/active`](https://oracleapex.com/ords/correctiondemo/data-requests/v1/sharing/active) | Who is using what, and until when |

The second one looks like this:

```json
{
  "items": [
    {
      "dataset_title": "Monthly spend by cost centre",
      "owner_department": "Finance",
      "requester": "John",
      "requester_department": "Operations",
      "approved_until": "2027-02-27"
    }
  ]
}
```

**About access.** Both links are open here so you can see the result. The data is made up.

In production, who uses what should not be public. `db/ords/protect_sharing_api.sql` puts OAuth2 on the sharing API. After that, a call without a token gets a 401. The catalogue is there to be searched, so it stays open.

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

## Upgrade

**From v1.1:** run `upgrade_v1_2.sql`, then import the new app over the old one.

**From v1.0:**

1. Take a backup.
2. Run `upgrade_v1_1.sql`. It moves your data into the new tables.
3. Run `upgrade_v1_2.sql`.
4. Import the new app over the old one, with the same application ID.

The v1.0 pages stop working after step 2, so do steps 2 to 4 in one go. Then check the Users page. Dataset owners are now approvers, and each has the department of their first dataset.
