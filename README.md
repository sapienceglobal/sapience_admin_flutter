# Sapience LMS Admin

Dedicated Institute Administrator Flutter application for **Sapience LMS** (`com.sapienceglobal.lmsadmin`).

Designed as a lightweight, role-isolated mobile console separate from the Student/Tutor app (`Sapience LMS`) so admins don't carry unused media/WebRTC/ML dependencies.

## Features
- **Auth & Security:** Admin-only role enforcement, 2FA verification, Forgot Password, Maintenance / Blocked / Suspended lock screens, Active Sessions & Activity Logs, Delete Account.
- **Home Dashboard:** Institute hero banner with plan badge & combined user quota bar, KPI cards, Fee Collection summary, Action Center, `fl_chart` performance analytics, Detailed Stats, Batch progress, Upcoming classes/exams, and Recent Activity.
- **People:** Students CRUD + join requests + link existing, Tutors CRUD + verify toggle + faculty requests, Bulk Invites (manual + CSV upload, resend/revoke, respects `allowInvites` & user cap), Leave Requests approve/reject.
- **Academics:** Courses CRUD + publish/suspend + thumbnail upload, Batches CRUD + student enrollment + announcements, Categories CRUD, Branches/Facilities CRUD.
- **Finance:** Fees invoice issuance (student or batch) & status updates, Earnings revenue charts, Tutor Payout processing.
- **Settings & System:** 3-tab Institute Settings (General & Contact, Theme & Branding with Superadmin lock rules, Access & Rules), Read-only Subscription & Quotas (with web management link), Zoom OAuth config, Dark Mode.

## Tech Stack
- Flutter / Dart (`provider`, `http`, `flutter_secure_storage`, `shared_preferences`, `fl_chart`, `image_picker`, `file_picker`, `url_launcher`, `shimmer`, `intl`)
- Backend API: `https://lms.sapienceglobal.com/api/proxy`
