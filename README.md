# LabRequest

A Ruby on Rails application for school science departments. Teachers request equipment for practical lessons; lab technicians maintain stock, review requests and plan preparation.

## Screenshots

![screen1](./screenshots/1.png)
![screen2](./screenshots/2.png)

## Run locally

Requires Ruby 4.0.6 and Bundler. SQLite is included through the `sqlite3` gem.

```sh
bundle install
bin/rails db:prepare
bin/rails server -p 3100
```

Open [LabRequest](http://localhost:3100). Use **Lab technician** or **Teacher** on the sign-in page to explore the Oakwood Academy demo. The demo is available locally and on the live site. No Microsoft credentials are needed for the demo.

Each new demo visitor gets their own sample school, inventory, staff and lessons, dated relative to the start of that demo. `db:seed` does not create shared demo accounts.

## Live demo

Choose **Lab technician** or **Teacher** on the sign-in page. A banner identifies the demo and lets you switch roles or exit. Role switching preserves your sample school and edits.

- Each browser session gets its own school and demo accounts; visitors do not share data.
- Demo sessions expire after two hours. Starting again creates fresh sample data.
- Demo accounts can request, cancel, approve and deny equipment requests and edit their sample inventory.
- Demo accounts cannot join real schools, create additional schools, create invitations or accept invitation links. Membership validation also prevents real accounts from joining demo schools.
- Use sample information only. Demo edits are disposable.
- Starting demos is limited to eight attempts per IP address every ten minutes; switching roles within an active demo does not consume this limit. At most 100 demo schools can exist at once.
- Expired demo data is removed before new demos are created and by the daily `lab-request-demo-cleanup.timer`. Real school data is excluded from cleanup.

`bin/deploy` installs and enables the cleanup service and timer with the same service-user isolation as the app. To inspect or run it on the server:

```sh
sudo systemctl status lab-request-demo-cleanup.timer
sudo systemctl start lab-request-demo-cleanup.service
sudo journalctl -u lab-request-demo-cleanup.service -n 30 --no-pager
```

For local cleanup, run `bin/rails demo:cleanup`.

## What is included

- Microsoft OAuth sign-in for personal Microsoft accounts and work or school accounts from any organization.
- Schools with separate inventories, members, invitations and requests. Microsoft provides sign-in; schools and memberships are managed by LabRequest.
- Teacher and technician membership roles, scoped to each school.
- Shareable invitation URLs; no email delivery or SMTP service required.
- Inventory with stock totals, storage locations, categories, preparation times and notes.
- Requests containing multiple equipment types and quantities, lesson dates/times, room, class and preparation notes.
- Technician approval or denial with an optional note to the teacher.
- Teacher cancellation, releasing any reserved stock immediately.
- Stock conflict checks that include equipment preparation time.
- Dashboard, request search and status filters, inventory search and category filters.
- Weekly timetable with arbitrary week selection and preparation start times.

## Microsoft sign-in setup

1. Create a web application registration in [Microsoft Entra](https://entra.microsoft.com/).
2. Select **Accounts in any organizational directory and personal Microsoft accounts**. The app uses Microsoft's `common` endpoint, accepting personal Microsoft accounts and work or school accounts from any organization. No tenant or email-domain allowlist is imposed.
3. Add a **Web** redirect URI: `http://localhost:3100/auth/microsoft/callback`. Also add the production **Web** redirect URI `/auth/microsoft/callback`.
4. Under Microsoft Graph API permissions, add delegated **User.Read**. Some schools require an administrator to approve consent.
5. Create a client secret. Keep its **value**, rather than the secret's ID.
6. Copy `.env.example` to `.env` and set `MICROSOFT_CLIENT_ID`, `MICROSOFT_CLIENT_SECRET`, and `APP_URL`. `.env` is ignored by Git and is **not automatically loaded**.
7. Load the variables into your shell, then restart Rails:

```sh
set -a
source .env
set +a
bin/rails server -p 3100
```

Sign-in uses OmniAuth's authorization-code flow with state verification, S256 PKCE and Rails CSRF protection on the initial POST. The server reads the user's immutable Graph ID, display name and email from `/v1.0/me`. Local identity is keyed by Microsoft ID, never by email alone. Access and refresh tokens are not persisted.

References: [Microsoft supported account types](https://learn.microsoft.com/en-us/entra/identity-platform/single-and-multi-tenant-apps), [Microsoft authorization-code flow](https://learn.microsoft.com/en-us/entra/identity-platform/v2-oauth2-auth-code-flow) and [Graph: get a user](https://learn.microsoft.com/en-us/graph/api/user-get?view=graph-rest-1.0).

Live Microsoft sign-in needs your app registration and credentials; automated tests use an OAuth mock.

## Invitation links

A technician opens **People & invitations**, chooses a role and creates a link. They can copy it and share it using their usual school communications. The app does not send messages.

- Links are cryptographically random, single-use and expire after seven days.
- Only a SHA-256 digest is stored in the database. The complete link is displayed once when created.
- A recipient must sign in with Microsoft and explicitly accept the invitation.
- By default, anyone with the link can accept it. The technician can optionally restrict it to a specific Microsoft email address.
- A technician can revoke any pending invitation.
- Existing membership roles are preserved when an existing member follows a link.
- Signing in alone never grants access to an existing school. A new user can create a separate school as its first technician.
- Users who belong to multiple schools can switch between their schools.

## Scheduling rules

Each request has an exact start and end time, entered in the school's time zone. Period names are not hard-coded, so different school timetables work without configuration.

Equipment is reserved from **lesson start minus its preparation time** until **lesson end**. Each request item snapshots its preparation time when submitted, so changing an inventory item does not silently move existing reservations.

Only approved requests reserve stock. Pending requests can show conflicts but do not hold equipment. Approval recalculates availability inside a school-level transaction; conflicting approvals are rejected. Stock edits use the same lock. SQLite uses immediate write transactions, and the organization row lock also supports PostgreSQL if the application is adapted to that database.

Availability uses the highest simultaneous demand within the requested interval, rather than adding all lessons across it. Reservations ending at an instant do not conflict with reservations starting at that instant. Different equipment types are treated as pooled stock, rather than individually serialized assets.

Approved stock cannot be reduced below future reservations, and equipment with upcoming approved reservations cannot be archived. Archiving preserves past request history. Only the requester can cancel their pending or approved request. Technicians can see all school requests; teachers see their own requests and the school's inventory.

Preparation reserves equipment, not technician working hours. There is no technician capacity scheduling, room conflict checking, holiday calendar or return tracking in this version.

## Checks

```sh
bin/rails test
bin/rails zeitwerk:check
bin/rubocop
bin/brakeman --no-pager
bin/bundler-audit
bin/importmap audit
```

Tests cover invitation expiry, revocation, single use, optional email restrictions, role preservation, school isolation, teacher permissions, approval and cancellation, preparation overlaps, stock limits, sequential lesson availability, invalid forms and week selection.
