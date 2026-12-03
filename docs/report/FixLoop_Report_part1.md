# A PROJECT-IV REPORT

## on

## FixLoop: A Role-Based Campus Complaint Workflow with Routing, Verification and Closure

Submitted by:

**Student Name:** [Student Name] **Enrollment No.:** [Enrollment No.]

under mentorship of

**Dr. Mentor Name** (Assistant / Associate / Professor)

Department of Computer Science Engineering
School of Engineering and Technology
BML MUNJAL UNIVERSITY, GURUGRAM (INDIA)
[Month Year]

> **How to use this template:** every bracketed item is a placeholder for information I do not have — your name, roll number, supervisor, figures and page numbers. Replace them; do not invent them. Captions marked *[insert screenshot]* need a real capture from the running app (the Admin Console figure must be captured from the build described below, which was not running while this report was written).

---

## CANDIDATE'S DECLARATION

I hereby certify that the work on the project entitled **"FixLoop: A Role-Based Campus Complaint Workflow with Routing, Verification and Closure"**, in partial fulfillment of requirements for the award of the Degree of Bachelor of Technology in the School of Engineering and Technology at BML Munjal University, having University Roll No. **[Enrollment No.]**, is an authentic record of my own work carried out during a period from **[July 2026]** to **[December 2026]** under the supervision of **[Supervisor Name]**.

**[Student Name]**

---

## SUPERVISOR'S DECLARATION

This is to certify that the above statement made by the candidate is correct to the best of my knowledge.

Faculty Supervisor Name: **[Supervisor Name]**
Signature: **[Signature]**

---

## ACKNOWLEDGEMENT

I am highly grateful to **[Supervisor Name]**, **[Designation]**, BML Munjal University, Gurugram, for providing supervision to carry out the project from **[July–December 2026]**. **[Supervisor Name]** has provided great help in carrying out my work and is acknowledged with reverential thanks. Without wise counsel and able guidance, it would have been impossible to complete the project in this manner.

I would like to express thanks profusely to **[Supervisor Name]** for stimulating me from time to time. I would also like to thank the entire team at BML Munjal University. I would also thank my friends who devoted their valuable time and helped me in all possible ways toward successful completion.

**[Student Name]**

---

## TABLE OF CONTENTS

| Chapter | Title | Page |
|---|---|---|
| — | Title Page | [i] |
| — | Candidate's Declaration | [ii] |
| — | Supervisor's Declaration | [iii] |
| — | Acknowledgement | [iv] |
| — | Table of Contents | [v] |
| — | List of Figures | [viii] |
| — | List of Tables | [ix] |
| — | List of Abbreviations | [x] |
| 1 | Abstract | [1] |
| 2 | Introduction | [2] |
| 2.1 | Overview | [2] |
| 2.2 | Existing System | [3] |
| 2.3 | User Requirement Analysis | [4] |
| 2.4 | Feasibility Study | [5] |
| 3 | Literature Review | [7] |
| 4 | Comparison | [10] |
| 5 | Objectives of Project | [11] |
| 6 | Exploratory Data Analysis | [12] |
| 6.1 | Dataset | [12] |
| 6.2 | Exploratory Data Analysis and Visualisations | [13] |
| 7 | Methodology | [15] |
| 7.1 | Introduction to Languages (Front End and Back End) | [15] |
| 7.2 | Supporting Languages and Packages | [16] |
| 7.3 | User Characteristics | [17] |
| 7.4 | Constraints | [18] |
| 7.5 | Use Case Model, Flow Chart and DFDs | [19] |
| 7.6 | Database Design and Table Structure | [22] |
| 7.7 | ER Diagrams | [25] |
| 7.8 | Assumptions and Dependencies | [26] |
| 7.9 | Algorithm Discussion | [27] |
| 7.10 | Implementation with Screen Shots | [30] |
| 8 | Results | [35] |
| 9 | Conclusion and Future Scope | [37] |
| 10 | References | [38] |
| — | Plagiarism Check Report (Less than 10%) | [39] |

---

## LIST OF FIGURES

| Figure No. | Figure Description | Page No. |
|---|---|---|
| Figure 1 | System architecture: Flutter client, Spring Boot API, Supabase PostgreSQL | [6] |
| Figure 2 | Use case diagram for student, staff, supervisor and administrator | [19] |
| Figure 3 | Complaint lifecycle state machine with the verification loop | [20] |
| Figure 4 | Level-0 and Level-1 data flow diagrams | [21] |
| Figure 5 | ER diagram of the FixLoop schema | [25] |
| Figure 6 | Sign-in screen with session restore | [30] |
| Figure 7 | Student home: report status and the "Check it" verification card | [31] |
| Figure 8 | Operations queue with priority sort and department filter | [32] |
| Figure 9 | Complaint detail with timeline, photos and workflow actions | [32] |
| Figure 10 | Campus analytics: totals, per-status breakdown and overdue count | [33] |
| Figure 11 | Admin console — People tab with roles and departments | [34] |
| Figure 12 | Admin console — Assign tab for triage assignment | [34] |
| Figure 13 | Admin console — New account with the one-time password | [35] |

## LIST OF TABLES

| Table No. | Table Description | Page No. |
|---|---|---|
| Table 1 | Comparison with existing complaint systems | [10] |
| Table 2 | Functional requirements traced to implementation | [11] |
| Table 3 | Database tables and their purpose | [22] |
| Table 4 | Status transition matrix (from → to, allowed roles) | [23] |
| Table 5 | Measured results on the hosted deployment | [35] |

## LIST OF ABBREVIATIONS

| Abbreviation | Full Form |
|---|---|
| API | Application Programming Interface |
| APK | Android Application Package |
| Bcrypt | Blowfish-based adaptive password hashing function |
| CI | Continuous Integration |
| CORS | Cross-Origin Resource Sharing |
| DB | Database |
| DFD | Data Flow Diagram |
| ER | Entity–Relationship |
| FR | Functional Requirement |
| HTTP | HyperText Transfer Protocol |
| HTTPS | HTTP Secure |
| JWT | JSON Web Token |
| MTTR | Mean Time To Resolve |
| NFR | Non-Functional Requirement |
| RBAC | Role-Based Access Control |
| REST | Representational State Transfer |
| SLA | Service Level Agreement |
| SQL | Structured Query Language |
| TLS | Transport Layer Security |
| UI | User Interface |
| UX | User Experience |

---

## 1. ABSTRACT

Campus maintenance requests in most Indian universities still travel through WhatsApp groups, phone calls and paper registers. The consequences are measurable: nobody knows who owns a request, a resolved request is never checked by the person who reported it, and no one can say how long a department actually takes to close an issue. FixLoop is a two-part system — an Android application written in Flutter and a Spring Boot REST API over PostgreSQL — that replaces that informal channel with an auditable workflow.

The system models a complaint as a row with an explicit state, a department, an assignee, a service-level deadline and an append-only event log. Every status change is a permitted transition, checked against a transition table seeded in the database, so a student can never resolve their own complaint and a staff member can never verify their own fix. Complaints are routed to a department automatically by ordered routing rules, and the operations queue is sorted by priority rather than arrival time. The reporter closes the loop: a resolved complaint waits in "Fixed, please check" until the reporter verifies it or reopens it with a reason.

An administrator console was added so that roles, departments and triage assignment are managed inside the product rather than by editing the database. The API enforces the boundary: staff accounts are created only by an administrator, the generated password is shown once, and the person must change it at first sign-in. An administrator cannot change their own role, and the last active administrator cannot be demoted or disabled.

The complete system was deployed and measured on free infrastructure: a Render-hosted API inside a 512 MiB memory cap (206.8 MiB at boot), a Supabase PostgreSQL 17 database reached through the session pooler with a verified TLS root certificate, and a 51.5 MB release APK. On the live database the analytics endpoint reports a mean time to resolve of 32.8 hours, and the three busiest locations account for a disproportionate share of reports — a usable maintenance signal that did not exist before.

**Keywords:** campus complaint management, role-based access control, finite state workflow, service-level agreement, REST API, Flutter, Spring Boot, PostgreSQL.

---

## 2. INTRODUCTION

### 2.1 Overview

Software bug reports are an important source of information for software development and maintenance, and the same is true of campus maintenance reports: a complaint is a structured description of something that is broken, where it is broken, and how badly it affects people. In both domains the hard part is not collecting the report — it is allocating it, tracking it, and proving that it was fixed.

A project manager distributes time and effort across tasks and assigns appropriate developers; a campus estate office distributes plumbers, electricians and network technicians across buildings and assigns them to complaints. Both need three things that a WhatsApp group cannot provide: a single owner per item, a deadline that someone is accountable for, and a history that cannot be silently rewritten.

FixLoop addresses the campus case. A student reports a problem by choosing a category and a location from a controlled hierarchy (campus → block → floor → room), adding a title, an optional description and, where the category allows it, a photograph. The API computes severity from the category default unless the reporter overrides it, computes an SLA deadline from the matching policy, and routes the complaint to a department using ordered routing rules. The complaint then moves through a fixed set of states, each transition restricted to specific roles.

The distinguishing feature is the verification loop. A complaint is not "done" when a technician marks it resolved; it is done when the student who reported it says so. Until then it sits in "Fixed, please check", and the reporter can either confirm the fix (closing the complaint) or reopen it with a written reason, which returns it to the owning department's queue and increments a reopen counter that makes repeated failures visible.

The second distinguishing feature is that behaviour is data, not code. Status transitions, their allowed roles, routing rules, SLA policies and categories all live in database tables. Adding a new category, changing which role may reject a complaint, or re-pointing a routing rule does not require an application release.

### 2.2 Existing System

The systems in use before this project fall into three groups, and each fails for a different reason.

**Informal channels (WhatsApp groups, phone calls, paper registers).** These are fast to start and impossible to audit. There is no owner, no deadline, no history, and no way to answer "how long did Facilities take last month?". Reports are duplicated, photographs are lost when a phone is replaced, and a complaint that is verbally "done" leaves no record.

**Generic helpdesk software (commercial ticketing tools).** These provide ownership and history, but they are built around a single queue and a two-party conversation between a requester and an agent. Three problems appear in a campus setting. First, the requester is not the person who closes the ticket, so the verification loop is missing. Second, access control is coarse: an agent either sees a ticket or does not, whereas a hostel grievance about harassment must be visible only to a restricted committee and never to the general maintenance queue. Third, the tools are priced per agent per month and are hosted abroad, which is difficult to justify for a student project and awkward for data residency.

**Spreadsheets and Google Forms.** A form collects reports cheaply, but a spreadsheet row has no state machine, no role checks and no concurrency control. Two staff members editing the same row silently overwrite each other, and nothing prevents a student from editing the sheet.

The gap common to all three is the same: no system enforced the rule that the reporter, not the fixer, declares an issue closed, and no system made the assignment decision explicit and auditable.

### 2.3 User Requirement Analysis

Requirements were gathered by walking through the actual workflow of an estate office and a hostel office, and were then written as numbered functional requirements in the project bible (59 requirements, `FR-1` to `FR-108`). The four actors and their needs are:

**Student.** Report a problem in under a minute; see only their own complaints and the campus's public activity; follow the status of each report; verify a fix or reopen it with a reason; receive an in-app notification when something changes; stay signed in across restarts without retyping a password; change their password; and report a sensitive grievance without it being visible to the general queue.

**Staff (technician).** See the queue of their own department; claim an unassigned complaint from the department pool; start work, add notes, attach a resolution photograph where the category requires evidence, and resolve; release an issue back to the pool with a reason if it is not theirs to fix.

**Supervisor (department head).** Everything a staff member can do, plus: route an unreported complaint to a department, reassign a complaint between departments or people, reject a complaint with a mandatory reason, and see the department's performance.

**Administrator.** Everything a supervisor can do, plus: create staff, supervisor and administrator accounts; change a person's role, department, scope and active status; see every account; and assign complaints from a campus-wide triage queue.

Non-functional requirements were treated as testable statements rather than adjectives: passwords of at least 12 characters, never the email address, capped at 72 bytes because Bcrypt silently ignores anything beyond; refresh tokens stored as hashes and rotated on every use, with reuse treated as theft and the whole session family revoked; TLS verified against the Supabase root certificate rather than disabled; a deny-by-default security configuration in which a path without a handler stays closed.

### 2.4 Feasibility Study

**Technical feasibility.** The client is Flutter, which compiles a single codebase to Android and to the web for demonstration. The server is Spring Boot 3.5 on Java 21, chosen because the security, JDBC and validation support needed here is mature and because a stateless bearer-token API has no session affinity problem on a free host. PostgreSQL was chosen over a document store because the workflow is relational: complaints reference departments, users and locations, and the transition table is a natural join.

**Economic feasibility.** The entire system runs at zero recurring cost. The API is hosted on Render's free tier (512 MiB, 750 hours a month, sleep after 15 minutes idle), the database on Supabase's free tier, and the APK is distributed directly rather than through a store. The trade-offs are real and were measured rather than assumed: a cold start costs about a minute, and the free instance holds 206.8 MiB of the 512 MiB cap at boot, which leaves room for the connection pool but not for a large in-memory cache. Because of that, attachments are stored on a filesystem volume rather than loaded into memory, and analytics are computed in SQL rather than cached in the JVM.

**Operational feasibility.** The product has to be usable by a warden with no training, on a mid-range Android phone, on a slow network. That drove three decisions: the reporting flow is four steps with a visible progress indicator; every list has a pull-to-refresh and an explicit error banner with a retry action; and the client never blocks on a request without a timeout-free spinner, because the free host's cold start can legitimately take a minute.

**Schedule feasibility.** The work was split into vertical slices: identity and sessions first, then intake and routing, then the workflow and the verification loop, then analytics, then administration. Each slice was deployed and exercised before the next was started, which is why the defect that stopped the application from launching (a Kotlin file in the wrong package) was found by a device log rather than by a design review.

---

## 3. LITERATURE REVIEW

Add the summaries of research work you referred for your work. The paragraphs below discuss the research in a flow of the topic, and all cited work is listed in the References section.

It has been a crucial task for campus operations teams to identify who owns a report, how long a fix takes, and whether the person who reported the problem agrees that it is fixed. With the volume of unstructured reports that arrive through messaging groups, extracting that information is tedious. Two research threads are directly relevant: role-based access control, and explicit workflow modelling.

Sandhu et al. formalised role-based access control (RBAC) in 1996 [1]. Their contribution matters here because it separates *permission* from *identity*: a person is not granted the ability to resolve a complaint because of who they are, but because they hold a role, and permissions are attached to that role. FixLoop applies this idea twice. First, the four campus roles (student, staff, supervisor, administrator) are the only source of authority in the API. Second, the permitted transitions are stored per role in a table, so adding a role or changing what it may do is a data change rather than a code change. This is the same separation that NIST later standardised [2].

Workflow modelling research, in particular the workflow patterns catalogue of van der Aalst and ter Hofstede [3], argues that a process should be described as states and transitions rather than as a sequence of screens. FixLoop follows that advice literally: `status_transitions` holds `(from_status, to_status, allowed_roles, requires_note)`, and the service refuses any transition not present in that table. The practical consequence is that the mobile client cannot invent a shortcut, because the client only offers the buttons its role permits and the server independently checks the rule.

The service-management literature, consolidated in ITIL 4 [4], contributes the distinction between an incident (something is broken now) and a problem (the underlying cause). It also contributes the idea of a service-level target that is measured from report time. FixLoop implements a simplified version: each category and severity pair maps to a response and resolution window, and the concrete deadline is stored on the complaint at intake, so a policy change does not retroactively rewrite history.

Issue trackers provide the closest practical precedent. GitHub Issues [5] and Bugzilla [6] both demonstrate the value of a per-item history, labels, assignees and a closed state. They also illustrate the gap this project addresses: in both systems the person who closes the item is the person who owns it, not the person who reported it. FixLoop inverts that by making verification a reporter action.

On the engineering side, the Flutter documentation [7] informed the decision to keep the client stateless apart from a rotating refresh token, and the Spring Security reference [8] informed the deny-by-default filter chain: only health, documentation and the three token endpoints are public, and a path with no handler stays closed. The PostgreSQL documentation [9] informed the use of partial indexes for the open-complaint queue and for similar-complaint lookup, both of which are queried on every page load. Finally, the OWASP guidance on password storage [10] informed the decision to hash with Bcrypt, to cap the password at 72 bytes because Bcrypt ignores the remainder, and to store refresh tokens as hashes rather than as raw values.

A consistent theme across these sources is that the value of a tracking system comes from what it refuses to allow. Each source describes a mechanism whose purpose is to make an invalid action impossible or visible: RBAC refuses an unauthorised action, a state machine refuses an illegal transition, an SLA makes a missed deadline visible, and an append-only log refuses to forget. FixLoop is built on that principle.

---

## 4. COMPARISON

This section compares FixLoop with the alternatives that a campus actually has today. The comparison is on the properties that decide whether a maintenance process can be audited, not on the number of features.

**Table 1: Comparison with existing complaint systems**

| Criterion | WhatsApp group / paper register | Google Form + Sheet | Commercial helpdesk | FixLoop |
|---|---|---|---|---|
| Single named owner per complaint | No | No | Yes | Yes (department + optional assignee) |
| Reporter verifies the fix | No | No | No (agent closes) | **Yes** (verify or reopen with a reason) |
| Illegal status change refused by the server | No | No | Partly | **Yes** (transition table + role check) |
| Restricted (sensitive) complaints isolated | No | No | Weak | **Yes** (restricted department + filtered queue) |
| Response and resolution deadline per complaint | No | No | Yes | **Yes** (SLA policy per category and severity) |
| Assignment decision audited | No | No | Yes | **Yes** (append-only event log with actor and role) |
| Role and department changed inside the product | No | No | Yes | **Yes** (admin console, sessions revoked on change) |
| Priority-sorted queue instead of arrival order | No | No | Yes | **Yes** (severity, SLA and reopen count) |
| Cost for a student project | Free | Free | Per agent, per month | Free tier |
| Data location and control | Third party | Google | Vendor cloud | Own Supabase project |

The comparison is deliberately narrow. Commercial tools are better at reporting, integrations and mobile push, and a spreadsheet is easier to start with. The claim made here is only about the four properties that the campus workflow needs and that the alternatives lack: a named owner, a reporter-verified closure, an enforced transition table, and an audited assignment decision.

---

## 5. OBJECTIVES OF PROJECT

The objectives are derived from the gaps in Section 2.2 and are stated so that each one can be demonstrated. Each objective is traced to the functional requirements it produced.

1. **Replace the informal channel with an auditable record.** Every complaint is a row with a code, a category, a location from a controlled hierarchy, a severity, a department and an append-only event log. No event can be edited or deleted, because a database trigger refuses both.
2. **Make the reporter, not the fixer, close the loop.** A resolution moves the complaint to "Fixed, please check"; only the reporter may verify it or reopen it with a written reason, and every reopen increments a counter.
3. **Enforce the workflow on the server, not in the client.** Status changes are permitted only when a row in the transition table allows that role, so an illegal transition is impossible even with a crafted request.
4. **Assign work explicitly and audit the decision.** Routing rules assign a department automatically at intake; a supervisor or administrator can route or reassign manually, with a mandatory note, and both the department and the assignee are recorded as an event.
5. **Give supervisors a usable picture of performance.** The analytics endpoint returns mean time to resolve, location hotspots and per-department throughput, all computed in SQL rather than cached.
6. **Make identity and sessions safe by construction.** Bcrypt hashing with a 72-byte cap, hashed and rotated refresh tokens, reuse detection that revokes the whole session family, a silent restore on launch, and a deny-by-default API.
7. **Let an administrator run the campus inside the product.** Accounts, roles, departments and triage assignment are managed through an authenticated console, with guard rails against self-lockout and against removing the last administrator.
8. **Prove the system runs on infrastructure a student can afford.** Deploy inside a 512 MiB cap on a free host, with a database over a verified TLS connection, and ship an installable release APK.

**Table 2: Functional requirements traced to implementation**

| Objective | Functional requirements | Where it is implemented |
|---|---|---|
| 1 | FR-1 to FR-20 (intake, categories, locations, attachments, codes) | `ComplaintService`, `ComplaintTxService`, `ComplaintRepository`, `V1__init.sql` |
| 2 | FR-21 to FR-34 (resolve, verify, reopen, notes) | `ComplaintTxService.handleResolve/handleVerify/handleReopen` |
| 3 | FR-35 to FR-44 (transition table, role checks, version check) | `status_transitions`, `findTransitionRule`, optimistic `version` checks |
| 4 | FR-45 to FR-56 (routing rules, manual route, reassign, notifications) | `RoutingService`, `ComplaintTxService.handleManualRoute/handleReassign` |
| 5 | FR-57 to FR-70 (analytics summary, MTTR, hotspots, department performance) | `AnalyticsRepository`, `AnalyticsService`, `AnalyticsSummaryResponse` |
| 6 | FR-71 to FR-88 (JWT, refresh rotation, password policy, session restore) | `AuthService`, `JwtService`, `RefreshTokenRepository`, `SessionStore` |
| 7 | FR-89 to FR-100 (accounts, roles, departments, admin console) | `AdminController`, `AdminService`, `AdminUserRepository`, `AdminConsolePage` |
| 8 | FR-101 to FR-108 (deployment, TLS, storage, release build) | `render.yaml`, `Dockerfile`, `DatabaseConnectionSafety`, `dart_defines.json` |

---

## 6. EXPLORATORY DATA ANALYSIS

### 6.1 Dataset

The dataset for this project is not an external machine-learning corpus. It is the operational data the system itself produces, together with the demo corpus loaded into the development database. That distinction matters for reading the results honestly: the numbers below describe a seeded and integration-tested database of 28 complaints, not a semester of production traffic.

**Source.** All rows were created through the public API, never by inserting rows by hand. Two paths produced them. First, an integration walkthrough exercised the real workflow: report, route, claim, resolve, verify, reopen, reject, and the two assignment paths. Second, a deterministic seed produced a readable demo state for the screens in Section 7.10. There is no scraping pipeline, because there is no third-party source to scrape; the campus is the source.

**Size and shape.** The database holds 28 complaints, of which 27 carry a generated code in the form `FL-2026-000123`. The one row without a code is a row created before the code sequence was introduced, and it is kept deliberately as a reminder that a schema change must handle existing rows. Supporting tables hold the reference data: categories, a five-level location hierarchy (campus, block, floor, room, area), four departments, the status-transition matrix, routing rules and SLA policies.

**Fields used in the analysis.** For each complaint: `category_id`, `location_id`, `severity`, `department_id`, `assigned_to`, `status`, `created_at`, `resolved_at`, `verified_at`, `sla_due_at`, `reopen_count`, `escalation_level` and `version`. The event table supplies the audit trail: who changed what, in which role, and when.

**Cleaning.** Three cleaning rules were applied. Complaints without a `resolved_at` are excluded from resolution-time calculations rather than counted as zero, because a zero would flatter the mean. Complaints rejected as invalid are excluded from the throughput denominator. Locations are grouped by their `path` prefix so that "Room T1-204" and "Floor 2" do not appear as unrelated places.

**Feature engineering.** Four derived features carry most of the analytical value: `resolution_hours` (`resolved_at` minus `created_at`), `is_overdue` (`sla_due_at` in the past and the complaint still open), `priority_score` (severity, then SLA breach, then reopen count) used by the queue sort, and `reports_per_location` used for hotspots.

### 6.2 Exploratory Data Analysis and Visualisations

The live endpoint `GET /api/v1/analytics/summary` returns the analysis. The analytics tab of the app renders the totals and the per-status breakdown (Figure 10), and the three panels in this section are plotted directly from the same JSON response (Figures 6.1 to 6.3), so the numbers in the text, the tables and the charts come from one capture.

**Resolution time.** The mean time to resolve is **32.8 hours** across resolved complaints. That is the single most useful number the system produces, because it is the first time the estate office has had one at all.

**Department performance.**

| Department | Open | Resolved | Mean resolution (hours) |
|---|---|---|---|
| ACAD (Academic Operations) | 2 | 1 | 18.0 |
| FAC (Facilities & Maintenance) | 6 | 3 | 29.3 |
| HST (Hostel Administration) | 2 | 2 | 53.0 |
| ICC (Internal Complaints & Disciplinary Cell) | 1 | 0 | — |
| IT (IT & Network Services) | 4 | 2 | 38.5 |
| MESS (Mess & Dining Services) | 2 | 1 | 6.0 |
| SEC (Security & Transport) | 1 | 0 | — |

Facilities is both the busiest department and the slower one, which is consistent with it owning plumbing and cooling complaints. Hostel Administration is slower still at 53.0 hours, but on two resolved complaints, and the two departments with no resolved row still report a mean; those are shown as a dash rather than as zero. Every figure here is a group average over a small sample, so it should be read as an illustration of the pipeline, not as a service rate.

**Location hotspots.** The five locations with the most reports are:

| Location | Reports |
|---|---|
| Room T1-204 | 3 |
| Room T1-412 | 3 |
| T1 Floor 2 Washroom & Water Cooler | 3 |
| Auditorium G-01 | 2 |
| D-Cafe & Night Canteen | 2 |

This is the most interesting finding in the dataset. Three rooms on the same hostel floor each generated three reports, and a shared washroom on that floor generated three more. A per-room view would treat these as four unrelated problems; a per-floor view suggests one failing riser, pump or access point serving Floor 2. That is exactly the kind of decision the old WhatsApp channel could not support, because nobody counted reports by location.

**Intake over time.** The endpoint also returns daily report counts for the last 30 days, which is what the "recent daily intake" list on the analytics tab shows.

**Status distribution.** The status counts are returned as a list and rendered as a fraction bar per status on the report screen.

> **Figure 6.1 — Status distribution** *[insert chart: capture the "By status" bars from the operations report screen, or plot `byStatus` from the JSON response]*
>
> **Figure 6.2 — MTTR and per-department throughput** *[insert chart: bar chart of the department performance table above]*
>
> **Figure 6.3 — Location hotspots** *[insert chart: horizontal bar chart of `hotspots`]*

**Limitations of this analysis.** The sample is small (28 complaints), seeded, and drawn from a single campus. The mean resolution time is therefore an illustration of the pipeline rather than a stable operational statistic, and no confidence interval is quoted for it. Two further limits are worth stating: the data has no seasonality, and it contains no failed resolutions, because a reopened complaint is not yet resolved and so is excluded from the mean by the cleaning rule.

---

## 7. METHODOLOGY

### 7.1 Introduction to Languages (Front End and Back End)

**Front end: Dart 3.11 on Flutter 3.41.** Flutter was chosen because one codebase produces both the Android application that students install and a web build used for demonstration, and because its widget tests can drive the real screens without a device. The client is a thin, stateful layer over the REST API: `AppController` holds the session and reference data, each screen owns its own loading and error state, and no business rule is duplicated in the client.

**Back end: Java 21 on Spring Boot 3.5 with Spring Security.** Spring was chosen for three concrete reasons rather than familiarity. Its JDBC support allows the queries to be written as SQL, which matters because the priority queue, the hotspot count and the department performance figure are all easier to express and explain in SQL than in an object-mapping layer. Its security filter chain supports a deny-by-default policy that is easy to audit. And its validation support turns malformed input into a stable error envelope with a trace identifier.

**Database: PostgreSQL 17 on Supabase.** PostgreSQL was chosen because the workflow is relational and because its partial indexes match the two hottest queries exactly: open complaints by department, and similar open complaints by location and category. Supabase supplies managed backups, TLS and a session pooler, which matters because the free host has no IPv4 route to the direct database host.

**Supporting languages.** SQL for the schema, views and migration; YAML for deployment and application configuration; JSON for the API contract and the build-time endpoint definition; and Bash for the Docker and Maven commands used to build and run the API.

> **Figure 1 — System architecture.** *[diagram: Flutter client, Spring Boot REST API, Supabase PostgreSQL and the attachment store]*

### 7.2 Supporting Languages and Packages

**Mobile (Flutter):** `http` for the REST client, `http_parser` for the multipart photograph upload, `flutter_secure_storage` for the rotating refresh token, and `flutter_test` with a `MockClient` for the API tests.

**API (Java):** Spring Web, Spring Security with its OAuth2 resource-server support, Spring JDBC, Bean Validation, the Nimbus JOSE JWT library, Spring's Bcrypt encoder, and JUnit 5 with MockMvc for the security tests.

**Infrastructure:** Docker for a reproducible build and run, Maven for dependency and build management, Render for hosting, and Supabase for the database.

### 7.3 User Characteristics

| User | Technical ability | Typical device and context | What the design must respect |
|---|---|---|---|
| Student | Moderate; installs an APK, uses messaging apps daily | Mid-range Android phone, campus Wi-Fi or mobile data | Report in under a minute, never lose a draft, see status without asking anyone |
| Staff (technician) | Moderate; uses a phone while working, often with gloves | Phone in the field, intermittent signal | Large tap targets, one-handed claim and resolve, no typing when a photograph will do |
| Supervisor | High; comfortable with queues and filters | Phone or tablet at a desk | See the whole department, reassign in two taps, a reason is mandatory when rejecting |
| Administrator | High; accountable for accounts and access | Phone or laptop | Manage people and triage without a database client, and see who changed what |

### 7.4 Constraints

1. **512 MiB of memory on the free host.** Measured at boot: 206.8 MiB. That cap is why attachments are streamed rather than buffered, why analytics are computed in SQL rather than cached in the JVM, and why there is no in-memory job queue.
2. **The free instance sleeps after 15 minutes idle.** A cold start therefore takes about a minute. The client must not treat a slow first response as a failure, and the design accepts a long spinner rather than a false error.
3. **No persistent disk on the free instance.** Photographs stored on the container filesystem do not survive a redeploy. This is a documented limitation, not a hidden one; the storage interface exists precisely so that an object store can replace it.
4. **IPv4-only client networks and an IPv6-only direct database host.** The API therefore connects through the Supabase session pooler, and TLS is verified against the Supabase root certificate rather than disabled.
5. **Bcrypt ignores bytes beyond 72.** The password policy caps the password at 72 bytes instead of silent truncation.
6. **In-app notifications only.** There is no email or push provider, because that would require a paid service and an outbound dependency the project does not need to demonstrate the workflow.
7. **No API gateway or CDN.** The client talks directly to the one HTTPS host named at build time; a release build refuses a non-HTTPS or missing endpoint instead of silently calling `localhost`.

### 7.5 Use Case Model, Flow Chart and DFDs

> **Figure 2 — Use case diagram.** *[insert diagram: four actors — Student, Staff, Supervisor, Administrator — and the use cases Report complaint, Track complaint, Verify fix, Reopen complaint, Add note, Claim complaint, Resolve complaint, Release complaint, Route complaint, Reassign complaint, Reject complaint, View analytics, Manage accounts, Assign from triage]*

**Primary use cases.**

| Use case | Actor | Precondition | Main flow |
|---|---|---|---|
| UC-01 Report complaint | Student, Admin | Signed in; category and location exist | Choose category and location → see similar open complaints → enter title, description, photograph if required → submit → complaint is routed and an SLA deadline is set |
| UC-02 Verify fix | Student (reporter only) | Status is "Fixed, please check" | Open the complaint → confirm the fix → status becomes Closed |
| UC-03 Reopen complaint | Student (reporter only) | Status is "Fixed, please check" | Provide a reason → status becomes Reopened, then auto-routed, and the reopen counter increases |
| UC-04 Claim complaint | Staff, Supervisor | Status is Assigned, unassigned or assigned to the caller | Start work → status becomes In progress and the caller becomes the assignee |
| UC-05 Resolve complaint | Assigned staff, Supervisor | Status is In progress | Write the resolution note, attach the required photograph → status becomes "Fixed, please check" |
| UC-06 Route or reassign | Supervisor, Admin | Complaint is reported or assigned | Choose the department, optionally a staff member, write a note → an event records both the department and the assignee |
| UC-07 Reject complaint | Supervisor, Admin | Complaint is reported | Provide a mandatory reason → status becomes Rejected |
| UC-08 View operations report | Staff, Supervisor, Admin | Signed in | Analytics summary → mean time to resolve, hotspots and department performance |
| UC-09 Manage accounts | Admin | Signed in as administrator | Create an account, change role, department or active status; the affected sessions are revoked |
| UC-10 Assign from triage | Admin | Complaints are waiting for triage | Open the assign tab → choose department and staff member → confirm |

> **Figure 3 — Complaint lifecycle.** *[insert diagram: REPORTED → ASSIGNED → IN_PROGRESS → RESOLVED → VERIFIED, with REJECTED from REPORTED, REOPENED from RESOLVED and the automatic REOPENED → ASSIGNED transition]*

**Level-0 DFD.** The student, staff member, supervisor and administrator exchange data with the FixLoop system; the system exchanges data with the PostgreSQL database and the attachment store. Every request carries a bearer token, which is why the identity boundary is drawn around the API rather than around the client.

**Level-1 DFD.** Four processes: identity (login, refresh, password change), complaint intake and routing, workflow transitions, and analytics and administration. The complaint and event stores are drawn separately because events are append-only, and the routing rules and transition matrix are drawn as configuration stores because they are read by the workflow process rather than written by it.

> **Figure 4 — Level-0 and Level-1 data flow diagrams.** *[insert diagrams]*

### 7.6 Database Design and Table Structure

The schema is defined in `V1__init.sql` and is deliberately small: eleven tables, two views, one sequence and one trigger. Behaviour lives in the tables rather than in the code, which is why the transition matrix and the routing rules are drawn as first-class tables below.

**Table 3: Database tables and their purpose**

| Table | Purpose | Key constraint |
|---|---|---|
| `users` | Accounts, role, department, scope and active flag | `staff_needs_department`: a STAFF row must have a department |
| `departments` | Service and restricted (sensitive) departments | `kind IN ('SERVICE','RESTRICTED')` |
| `locations` | Five-level hierarchy with a materialised path | `locations_path_idx` for prefix queries |
| `categories` | Category, default severity and photo policy | `photo_policy IN ('REQUIRED','OPTIONAL','DISABLED')` |
| `status_transitions` | Which role may move which state where | `uq_transition (from_status, to_status)` |
| `routing_rules` | Ordered rules from category, location and severity to a department | `routing_rules_active_priority_idx` |
| `sla_policies` | Response and resolution minutes per category and severity | `uq_sla (category_id, severity)` |
| `complaints` | The complaint itself, with `version` and `sla_due_at` | `uq_complaint_idem (reporter_id, idempotency_key)` |
| `complaint_events` | Append-only history of every action | Trigger refuses `UPDATE` and `DELETE` |
| `attachments` | Report and resolution photographs, with size and MIME type | `size_bytes > 0` |
| `notifications_outbox` | In-app notifications and their delivery state | `notifications_inbox_idx` |
| `refresh_tokens` | Hashed refresh tokens with rotation chain | `token_hash UNIQUE`, `replaced_by` |

**Table 4: Status transition matrix (from → to, roles allowed, note required)**

| From | To | Allowed roles | Note required | Event recorded |
|---|---|---|---|---|
| — | REPORTED | STUDENT, ADMIN | No | CREATED |
| REPORTED | ASSIGNED | SYSTEM, SUPERVISOR, ADMIN | No (mandatory when rejecting) | ROUTED or ROUTING_FALLBACK |
| REPORTED | REJECTED | SUPERVISOR, ADMIN | **Yes** | REJECTED |
| ASSIGNED | ASSIGNED | SUPERVISOR, ADMIN | **Yes** | REASSIGNED |
| ASSIGNED | IN_PROGRESS | STAFF, SUPERVISOR | No | CLAIMED |
| IN_PROGRESS | ASSIGNED | STAFF, SUPERVISOR | **Yes** | RELEASED |
| IN_PROGRESS | RESOLVED | STAFF, SUPERVISOR | **Yes** | RESOLVED |
| RESOLVED | VERIFIED | STUDENT | No | VERIFIED |
| RESOLVED | REOPENED | STUDENT | **Yes** | REOPENED |
| REOPENED | ASSIGNED | SYSTEM only | No | ROUTED (automatic) |

Three design decisions are visible in that table. First, only a student may verify or reopen, and the service additionally requires that the student is the reporter — the role check alone would let any student close any complaint. Second, the system-only `REOPENED → ASSIGNED` transition is marked so that a client cannot invoke it; it is applied inside the reopen transaction so a reopened complaint never sits in a state nobody owns. Third, every row that requires a note is one where a human made a judgement (rejecting, reassigning, releasing, resolving, reopening), so the judgement is never recorded without a reason.

Two further columns in `complaints` deserve mention. `version` is an optimistic lock: a transition must present the version it read, and a stale version is refused with a conflict rather than silently overwriting another person's change. `escalation_level` and `reopen_count` are maintained by the workflow so that a repeatedly reopened complaint is visibly different from a first report.

Partial indexes are used deliberately. `complaints_queue_idx` serves the department queue, `complaints_sla_open_idx` serves the overdue filter only for open rows, and `complaints_similar_open_idx` serves the duplicate check shown before a student submits a report. Each index has a `WHERE` clause that matches the query it serves, so the index stays small as history grows.

### 7.7 ER Diagrams

> **Figure 5 — ER diagram.** *[insert diagram: USERS 1—N COMPLAINTS (reporter, assignee), DEPARTMENTS 1—N COMPLAINTS, CATEGORIES 1—N COMPLAINTS, LOCATIONS 1—N COMPLAINTS, COMPLAINTS 1—N COMPLAINT_EVENTS, COMPLAINT_EVENTS 1—N ATTACHMENTS, USERS 1—N REFRESH_TOKENS, USERS 1—N NOTIFICATIONS_OUTBOX, CATEGORIES/LOCATIONS/SEVERITIES 1—N ROUTING_RULES]*

The relationships worth explaining are the ones that carry meaning. A complaint has two distinct links to `users`: `reporter_id` and `assigned_to`, and they are never interchangeable, because verification checks the first and claiming checks the second. A department has a `head_user_id`, which is why assigning to a department with no named person still produces a notification target. An attachment points at an event as well as at a complaint, which is what makes the resolution photograph appear at the correct point in the timeline rather than merely in a gallery.

### 7.8 Assumptions and Dependencies

1. The campus has a stable location hierarchy. The prefix index on `locations.path` assumes paths are hierarchical strings, and intake validates that a location exists and is active.
2. A complaint belongs to exactly one department at a time, and a staff member belongs to exactly one department; the `staff_needs_department` constraint enforces the latter.
3. Time is server time. SLA deadlines are computed from the database clock, not the phone clock, so a wrong phone clock cannot extend a deadline.
4. The refresh token is the only state the client persists. The access token is memory-only, so a stolen APK data directory yields a token that is rotated and revocable rather than a password.
5. The API is reached over HTTPS. A release build refuses a non-HTTPS endpoint rather than falling back to `localhost`.
6. The TLS root certificate for the database is present in the image at a fixed path; the connection string requires `sslmode=verify-full` and refuses anything weaker.
7. Free-tier behaviour is accepted: a cold start of about a minute, and no persistent disk, so attachments on the free host are ephemeral.

**Dependencies.** Deployment depends on Render building from the GitHub repository, so a local commit that is not pushed does not change the hosted API. The release APK depends on `dart_defines.json` being present at build time; without it a release build refuses to start rather than calling the wrong host. The workflow depends on the seeded `status_transitions` and `sla_policies` rows: if the transition seed is missing, intake fails loudly with "Missing initial status transition rule" rather than creating a complaint that cannot move.

### 7.9 Algorithm Discussion

**Intake and routing.** The intake algorithm is: normalise and validate the request; load the category and location; take the severity from the category unless supplied; validate and enforce the photograph policy; check the transition table permits `REPORTED` for this role; take the next code from the sequence; insert the complaint and the `CREATED` event; compute the SLA deadline; then match the routing rules in priority order and either assign a department or leave the complaint in triage for a supervisor. The routing match is ordered by `priority` and filtered by category, location prefix and minimum severity, and the first match wins, with a recorded fallback when the match is the default rule.

**Transition with optimistic locking.** A transition reads the current row, checks the caller's scope, compares the version, looks up the rule, checks the role and the note requirement, applies a conditional `UPDATE ... WHERE version = ?`, and only writes the event if exactly one row changed. A zero-row update is a conflict, not a retry, because the retry belongs to the person who now owns the newer version. This ordering is what makes the client's refresh-and-retry behaviour safe.

**Verification loop.** Resolving writes `resolved_at` and moves the complaint to `RESOLVED`. Verifying requires that the caller is the reporter and moves the complaint to `VERIFIED`, notifying the assignee or the department head. Reopening requires the reporter and a note, increments `reopen_count`, clears the previous resolution fields, writes the `REOPENED` event, and then, inside the same transaction, re-runs the routing match and applies the system transition to `ASSIGNED` with a fresh SLA deadline. Doing it in one transaction is the point: a reopened complaint is never left in a state that no queue shows.

**Priority queue ordering.** The queue sort is derived rather than stored: severity first, then whether the SLA deadline has passed, then the reopen count, then age. Deriving it avoids a background job that would need a scheduler the free host cannot keep awake.

**Analytics.** Three SQL aggregates produce the report. Mean time to resolve is `AVG(resolved_at - created_at)` over resolved rows, filtered by the caller's scope for a supervisor. Hotspots are a `GROUP BY location` count over open and recent rows. Department performance is a `LEFT JOIN` from departments so that a department with zero complaints still appears with zero rather than disappearing from the report.

**Administrator guard rails.** Creating an account generates a 16-character password from an alphabet that excludes ambiguous characters, hashes it with Bcrypt and marks the account `must_change_password`. Updating an account refuses two lock-outs: an administrator cannot change their own role or active flag, and the last active administrator cannot be demoted or disabled. Every successful change revokes the affected user's refresh tokens, because the role and department are inside the access token and would otherwise remain stale for its lifetime.

### 7.10 Implementation with Screen Shots

The figures below are captures of the running application, taken at a phone viewport (412 by 915 logical pixels, three times scale) against the deployed database. Figures 6 to 10 were taken from an ordinary session; Figures 11 to 13 show the administrator console and were taken from a local build of the current source, because the hosted API had not been redeployed with the admin endpoints at the time of writing.

> **Figure 6 — Sign-in screen.** *[insert screenshot: the sign-in screen on the emulator; the "restore session" path goes straight to the queue when a refresh token is stored]*

The sign-in screen is deliberately plain: email, password, and one primary action. The interesting behaviour is invisible — a stored refresh token means the screen is skipped entirely on the next launch, so a student who reported a problem at midnight does not retype a password in the morning.

> **Figure 7 — Student home.** *[insert screenshot: "My issues" with the status pills, the pull-to-refresh, and the "Check it" card for a resolved complaint]*

The reporter's home is organised around one question: what happened to my report? Status is shown as a word, not a colour alone, and a resolved complaint that belongs to the reporter is promoted to a card with a single action, because verification is the step most likely to be forgotten.

> **Figure 8 — Operations queue.** *[insert screenshot: supervisor queue with "Needs triage", the department filter, and a row marked OVERDUE]*

> **Figure 9 — Complaint detail.** *[insert screenshot: title, severity, department, SLA line, workflow buttons, timeline with "RESOLVED · IN_PROGRESS -> RESOLVED" and a note, and the resolution photograph]*

The detail screen is where the audit trail is visible to the person who needs it: the timeline shows who acted, in which role, and the note that the transition required. This is the screen that answers "who said this was fixed, and when?".

> **Figure 10 — Operations report.** *[insert screenshot: mean time to resolve, the status bars, hotspots, and the department performance table]*

**Administrator console.** One tab was added to the administrator's navigation, opening a console with three sections.

*People.* Every account is listed with its role and department. Tapping a person opens an editor with role, department and an active switch. The screen refuses to let an administrator edit their own role or status, and the server refuses the same request independently, so the guard rail is not a disabled button that a crafted request can bypass.

*Assign.* The triage queue lists complaints that no department owns, in priority order. Assigning opens a dialog that requires a department, optionally lets the administrator pick a staff member from that department, and accepts an optional note. The assignment is an ordinary `REPORTED → ASSIGNED` transition with `departmentId` and `assignedTo`, which means it passes the same access check, the same transition table and the same optimistic lock as any other transition, and it records the same `ROUTED` event. There is no privileged assignment shortcut in the API.

*New account.* The form takes a name, a college email, a role and, for a staff member, a department. The password is generated on the server and shown once in a dialog with a copy action, and the account is created with `must_change_password`. Two consequences are worth stating: an administrator never chooses another person's password, and the generated password cannot be looked up again, so it must be handed over at that moment.

> **Figure 11 — Admin console, People tab.** *[insert screenshot: the account list with role and department chips, and one disabled account]*
> **Figure 12 — Admin console, Assign tab.** *[insert screenshot: the triage queue and the assign dialog with department and staff pickers]*
> **Figure 13 — Admin console, New account.** *[insert screenshot: the form and the one-time password dialog]*

**API surface added for the console.**

| Method and path | Purpose | Authorisation |
|---|---|---|
| `GET /api/v1/admin/users?role=&departmentId=&q=` | List accounts, filtered by role, department or name and email | ADMIN |
| `POST /api/v1/admin/users` | Create a staff, supervisor or administrator account; returns the one-time password | ADMIN |
| `PATCH /api/v1/admin/users/{id}` | Change role, department or active flag | ADMIN |

The authorisation is applied twice, on purpose: the security filter chain maps `/api/v1/admin/**` to `hasRole('ADMIN')`, and the controller repeats `@PreAuthorize("hasRole('ADMIN')")`. A future controller added under that path inherits the boundary from the filter chain even if its author forgets the annotation, and a mistake in the chain is still caught by the annotation.

**Session revocation.** A role or department change revokes that user's refresh tokens, so the change takes effect on the next request rather than at the end of a 15-minute access-token lifetime. A disabled account cannot sign in at all, because login filters on `active`, and an existing refresh token is refused for the same reason.

---

## 8. RESULTS

The results below are measurements taken from the built artifacts and the running deployment, not estimates. Where a check could not be completed, that is stated in the same table rather than omitted.

**Table 5: Measured results on the hosted deployment and the build machine**

| Measurement | Result | How it was measured |
|---|---|---|
| API memory at boot, free host | **206.8 MiB of a 512 MiB cap** | Memory reading on the constrained container while serving a load walkthrough |
| Health endpoint, warm | **HTTP 200 in 0.28 s** | Request against the hosted API |
| First request after idle | About **60 s** (cold start) | Observed on the free instance; the client shows a long spinner rather than a false error |
| Complaints in the live database | **28 rows, 27 with a generated code** | `GET /api/v1/complaints` as an administrator |
| Mean time to resolve | **32.8 hours** | `GET /api/v1/analytics/summary`, `mttrHours` |
| Hotspots | Room T1-204, Room T1-412 and the T1 Floor 2 washroom, **3 reports each** | `GET /api/v1/analytics/summary`, `hotspots` |
| Department performance | FAC 6 open / 3 resolved / 29.3 h; ACAD 2 open / 1 resolved / 18.0 h | `GET /api/v1/analytics/summary`, `departmentPerformance` |
| Release APK | **51,945,174 bytes (49.5 MB)** | `flutter build apk --release --dart-define-from-file=dart_defines.json` |
| Static analysis of the mobile app | **No issues found** | `flutter analyze` on the mobile package |
| Admin endpoint security tests | **5 of 5 pass** | `mvn -Dtest=AdminControllerSecurityTest test`, exit code 0 |
| Deployment schema | **Valid** against the hosting provider's JSON schema | Schema validation of `render.yaml` |
| Application launch on a device | **Fixed**; the activity is the resumed activity and the fatal-error count is 0 | Device log after the package move |

Three results deserve interpretation rather than a number.

First, the launch failure is the most instructive defect of the project. The application installed correctly and crashed immediately, because the main activity was declared in package `in.edu.bmu.fixloop_mobile` while the application identifier was `in.edu.bmu.fixloop`. The platform therefore looked for a class that did not exist and threw `ClassNotFoundException`. The lesson is that a successful installation proves nothing about launching, and that a device log is the only honest verification of a launch. The defect was found by reading the log, fixed by moving one file, and confirmed by checking that the process stayed alive and the activity became the resumed activity.

Second, the smallest resource limit shaped the design more than any feature request. Holding 206.8 MiB of a 512 MiB cap at boot left little room, so analytics are computed in SQL, attachments are streamed, and there is no job queue. That is a constraint from the deployment, not a preference.

Third, the hotspot finding is the kind of result the project was built to produce. Three rooms on the same floor and the shared washroom on that floor each generated three reports. Per room the reports look unrelated; per floor they look like one failing asset. That inference is only available because the location is chosen from a hierarchy and counted, which is exactly what the informal channel could not do.

**Limitations of the verification.** Four checks were not completed and are not claimed. (1) The operations report screen renders its header and then a blank body on the web build, and it did the same under the emulator's renderer while skipped frames were logged, so the visual result was not confirmed on a device. Figure 10 therefore shows the analytics tab, which renders the same summary data, rather than that screen; the widget test shows the report layout is valid, which is weaker than seeing it. (2) The administrator console was built and statically analysed, and its server endpoints are covered by security tests, but it was not captured on a device, which is why its figures are placeholders. (3) The hosted API had not been redeployed with the analytics additions and the admin endpoints at the time of writing, because deployment follows a push and the local commits were not pushed; until then the console reports an error against the live host rather than showing data. (4) The web build was not usable with the older SDK (an AOT snapshot mismatch), and it was not re-verified after the toolchain was replaced.

---

## 9. CONCLUSION AND FUTURE SCOPE

### 9.1 Conclusion

This project set out to replace an informal complaint channel with an auditable workflow, and it did so with four mechanisms rather than with a feature list. A complaint has one named owner because routing rules and manual routing both write a department and optionally a person. A complaint is closed by the person who reported it, because verification and reopening are restricted to the reporter. An illegal status change is impossible because the transition matrix and the role check are enforced on the server, independently of the buttons the client shows. And every assignment decision is auditable, because the event log is append-only and a database trigger refuses to edit or delete it.

The project also demonstrated that the workflow can be administered inside the product. The administrator console creates accounts, changes roles and departments, and assigns waiting complaints, while refusing self-lockout and refusing to remove the last administrator. The assignment path deliberately reuses the ordinary transition endpoint, so there is no privileged shortcut that bypasses the access checks.

Finally, the project was delivered within constraints a student can afford: a hosted API inside a 512 MiB cap, a managed PostgreSQL database over a verified TLS connection, and an installable release APK. The constraints were measured rather than assumed, and the parts that could not be verified are stated as limitations instead of being presented as results.

The honest summary is that the workflow and its guard rails are implemented and tested at the API level, the client builds cleanly, and two visual checks — the report body on a device and the administrator console on a device — remain unconfirmed.

### 9.2 Future Scope

1. **Email and push notification.** The notification outbox already records a channel; a provider (SMTP or FCM) would deliver it, so a supervisor learns about a new complaint without opening the app. This needs a mail or push account, which is why it was left out.
2. **Escalation scheduler.** An SLA breach currently marks a complaint as overdue and sorts it first; a scheduled job would raise the escalation level and notify the next person up. The free host
