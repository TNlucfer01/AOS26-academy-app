AOS26

# 11 · Academy app: screens, flows and wireframes

> **What this is:** the UI plan for the **Academy app** (Flutter, phone, portrait), agreed with Aathi on 2026-12-14 in a Wayfinder session. It is the input for `/to-spec`. Nothing here is built yet.
> **Sources:** Obsidian notes `MT-AB-Academy.md` and `MT-AB-A-studentpage.md` (D-14), the step files 00 to 10, the glossary, and the backend as it is on `main`.
> **Not in this file:** the Student app, the Flutter code, reports, teacher logins, batches (future idea in the Obsidian note).

## 1. Decisions (AD-n = Academy app decision)

| ID | Decision |
|----|----------|
| AD-1 | **Login:** one login per academy (the owner). Email + password. "Forgot password" emails a reset link. The app stays logged in until **Log out**. 5 wrong passwords pause login for 15 minutes (D-27). No sign-up in the app. |
| AD-2 | **Navigation:** 5 bottom tabs: **Home, Students, Assessments, Competitions, Promote**. A **profile icon** on Home opens Profile (plan and payments, academy details, change password, help, log out). |
| AD-3 | **Lists on a phone:** flat list rows with dividers (name on top, level and status under it), filter chips above, tap a row for its page. The website's "data tables, never cards" rule stays for the website. |
| AD-4 | **Blocked states:** **Expired** = a banner on every tab with the end date and **Renew**; blocked buttons stay visible and a tap explains why and offers Renew (the server sends the reason). **Login paused** = the login screen shows the owner's reason and a WhatsApp Markitech link. **Not paid yet** never reaches the app (no login). |
| AD-5 | **Payments:** a Razorpay **payment link** opened over the app. On return the app shows "Waiting for payment", then "Paid" when the webhook settles it. In-app checkout can come later. |
| AD-6 | **Home:** header (logo, academy name, profile icon); plan warning from 7 days before the end (becomes the expired banner after); tiles: students used / limit, credits left, plan end date; **Needs you** (waiting approval, unpaid competition entries); **last test graph** and **top student per level**; recent assessments (running now first) with took count and average; quick buttons **Add student**, **New assessment**. |
| AD-7 | **Students:** Add form has **Add and send login** (approves now) and **Save for later** (Waiting approval, still counts toward the limit). Press and hold to select many, then one **Change level** with one reason. |
| AD-8 | **Student page** (from Students or from results): header with all details, **growth graph** (accuracy and time), marks table (test, date, level, marks, time). Actions: Edit, Change level (reason, saved as a Promotion), **Send login again** (new password), Delete (type the name; can't be undone). Certificates made after a promotion (D-7) show here. Tapping a marks row to see the paper = version 2. |
| AD-9 | **Delete guard:** a student with a paid competition registration whose results aren't out can't be deleted; Delete explains why (D-65). Deleting withdraws their unpaid registrations. |
| AD-10 | **New assessment** = 4 steps: 1 details (name, **one time limit** for everyone, default 10 min, **end date and time**), 2 students, 3 **question counts per level**, 4 review and Send. |
| AD-11 | **Counts per level:** each level in the assessment gets its own add/sub, multiply, divide counts, prefilled from the level's usual mix and editable. Levels without multiply or divide don't show those boxes. |
| AD-12 | **End time:** the assessment closes by itself at the end time. The academy can **Close early** or **move the end time** while it's open. A student who started before the end keeps their full minutes, then is auto-submitted. |
| AD-13 | **Credits:** Send is **blocked** when credits left < students picked; the review says how many are missing and offers **Remove students** or **Buy add-on**. Credits are **held at Send** and unused ones come back when it ends. |
| AD-14 | **After Send:** students can be added until the end (holds more credits); students who haven't started can be removed (credit comes back). Send messages each parent (WhatsApp / email) with the test name, end time and a link into the Student app. |
| AD-15 | **Results:** grouped **by level**, sorted by marks, **"Rank in Level 2"**. Row: rank, name, marks (46/50), time. Students see their marks on submit (no release step). A **Not taken yet** group at the bottom with one **Remind** button (messages those parents). |
| AD-16 | **Promote tab** (Obsidian note): every student in a list; filters marks, test (several), level (one). Tick students, **Promote** opens a dialog listing them to confirm, each moves up one level with a reason. Plus a **notification log**. The system never promotes on its own (D-6). |
| AD-17 | **Plan and payments** (profile): package, end date, students used / limit, credits left + history; **Renew** (1, 3, 6 or 12 months, price × months + 18% GST, days left carry over, credits left end, so early renewal warns "Your 340 credits left will end"); **Change package** (new limits now, end date stays; a smaller limit than current students warns that adding is blocked until under it); **Buy add-on**; payments list. |
| AD-18 | **Competitions:** fee **per competition** set by the owner; at ₹0 the app skips the payment step. Register = tick students (level filter, already registered greyed), one slot for all (9 am to 9 pm, one hour each) with a per-student change, review fee × count, **Pay now** or **Pay later** (until the first slot opens; unpaid are then deleted, D-53, D-56). Move slot / withdraw unpaid until registration closes (D-62, D-66, D-67); the UI intentionally keeps Move slot and unpaid Withdraw clickable after registration closes so tapping them surfaces the server's explanation. Works with an expired plan (D-64). |
| AD-19 | **Theme:** the app uses the website's colour roles (`front/src/tokens.css` in `TNlucfer01/AOS26`): Markitech blue `#1B4DB1` for main buttons, links and the active tab, navy, a gold accent used sparingly, and the same text, success, warning and danger colours. **Inter** font, **light theme only** (D-45), 8 px corners, 48 px tall buttons. All of it lives in **one Flutter theme file**; screens use the roles and text styles, never raw colours or font sizes, so a brand change is one edit (D-42, D-43). Chosen 2026-12-18. |

## 2. Screen list

| ID | Screen | Tab | Decisions |
|----|--------|-----|-----------|
| A-01 | Login | – | AD-1, AD-4 |
| A-02 | Forgot password | – | AD-1 |
| A-03 | Home | Home | AD-6 |
| A-04 | Profile | Home (icon) | AD-2 |
| A-05 | Plan and payments | Profile | AD-17, AD-5 |
| A-06 | Renew / Change package / Buy add-on | Profile | AD-17 |
| A-07 | Students list | Students | AD-3, AD-7 |
| A-08 | Add / Edit student | Students | AD-7 |
| A-09 | Student page | Students | AD-8, AD-9 |
| A-10 | Assessments list | Assessments | AD-3 |
| A-11 | New assessment (4 steps) | Assessments | AD-10 to AD-13 |
| A-12 | Assessment page and results | Assessments | AD-12, AD-14, AD-15 |
| A-13 | Promote | Promote | AD-16 |
| A-14 | Competitions list | Competitions | AD-18 |
| A-15 | Competition page (my registrations) | Competitions | AD-18 |
| A-16 | Register students | Competitions | AD-18 |
| A-17 | Payment waiting / paid | any | AD-5 |

## 3. Main flows

### FA-1 · Add and approve a student
```mermaid
flowchart TD
  A[Students > +] --> B[Form: name, parents, contacts, WhatsApp, email, level]
  B --> C{Button}
  C -- Add and send login --> D{Under student limit?}
  C -- Save for later --> E[Waiting approval, counts toward limit]
  D -- No --> F[Limit reached: Buy add-on or Change package]
  D -- Yes --> G[Active, password made, login sent to parent, shown once]
  E --> H[Later: Approve] --> D
```

### FA-2 · New assessment and Send
```mermaid
flowchart TD
  A[Assessments > New] --> B[1 Name, time limit, end date and time]
  B --> C[2 Pick students, level chips]
  C --> D[3 Counts per level, prefilled]
  D --> E{4 Credits left >= students?}
  E -- No --> F[Need 24, have 10: Remove students or Buy add-on] --> C
  E -- Yes --> G[Send: credits held, parents messaged]
  G --> H[Open until end time or Close early]
  H --> I[Results by level; Remind not taken]
  H --> J[End: unused credits come back]
```

### FA-3 · Promote
```mermaid
flowchart TD
  A[Promote tab] --> B[Filter marks, tests, level]
  B --> C[Tick students] --> D[Promote: dialog lists them + reason]
  D --> E[Confirm: each moves up one level, Promotion saved, certificate made]
```

### FA-4 · Register for a competition
```mermaid
flowchart TD
  A[Competitions > open one] --> B[Register: tick students]
  B --> C[Slot for all, change per student]
  C --> D{Seats left?}
  D -- No --> E[Only N seats left: untick some]
  D -- Yes --> F{Fee is 0?}
  F -- Yes --> G[Registered and paid]
  F -- No --> H{Pay now?}
  H -- Now --> I[Payment link > Waiting > Paid]
  H -- Later --> J[Unpaid until first slot opens, then deleted]
```

## 4. Wireframes (phone, portrait)

### A-03 · Home
```
+------------------------------+
| [logo] Sri Abacus       (o)  |  <- profile
| Plan ends 20 Dec. [Renew]    |  <- from 7 days before
| +--------+--------+--------+ |
| | 82/100 | 340    | 20 Dec | |
| |students| credits| ends   | |
| +--------+--------+--------+ |
| Needs you                    |
|  3 waiting approval       >  |
|  5 unpaid competition     >  |
| Last test: Monthly Dec       |
|  [ bar graph by level ]      |
| Top in each level            |
|  L1 Asha K. 98   L2 Ravi 95  |
| Recent assessments           |
|  Weekly 14 · open · 12/24  > |
| [+ Add student][+ New test]  |
|------------------------------|
| Home Stud Assess Comp Promote|
+------------------------------+
```

### A-07 · Students
```
+------------------------------+
| Students (82)            [+] |
| [ Search name or roll no ]   |
| (All)(Waiting 3)(L1)(L2)...  |
|------------------------------|
| Asha K.                    > |
| Level 2 · Active             |
|------------------------------|
| Ravi M.                    > |
| Level 1 · Waiting approval   |
+------------------------------+
Press and hold a row to select many > [Change level]
```

### A-09 · Student page
```
+------------------------------+
| < Students              [:]  |  <- Edit, Send login again, Delete
| Asha K. · AB10042 · Level 2  |
| Parent S. K. · +91 98xxx     |
| [ Change level ]             |
| Growth                       |
|  [ accuracy and time graph ] |
| Tests                        |
|  Monthly Dec  L2 46/50 08:12 |
|  Monthly Nov  L1 44/50 09:40 |
| Certificates                 |
|  Level 1 > Level 2 · 5 Dec   |
+------------------------------+
```

### A-11 · New assessment, step 3
```
+------------------------------+
| < New assessment  step 3/4   |
| Questions                    |
| Level 2 · 14 students        |
|  Add / subtract      [ 20 ]  |
| Level 5 · 10 students        |
|  Add / subtract      [ 12 ]  |
|  Multiply            [  4 ]  |
|  Divide              [  4 ]  |
| Each level starts from its   |
| usual mix. Change any number.|
| [        Next: review      ] |
+------------------------------+
```

### A-11 · New assessment, step 4 (short of credits)
```
+------------------------------+
| < New assessment  step 4/4   |
| Weekly 14 · 10 min           |
| Ends 18 Dec, 8:00 pm         |
| 24 students · L2, L5         |
| ! You need 24 credits and    |
|   have 10.                   |
| [ Remove students ]          |
| [ Buy add-on ]               |
| [ Send ] (off)               |
+------------------------------+
```

### A-12 · Assessment results
```
+------------------------------+
| < Weekly 14        [Close]   |
| Open · ends 18 Dec 8:00 pm   |
| Took 12 of 24 · avg 41/50    |
| Level 2                      |
|  1  Asha K.     46/50  08:12 |
|  2  Meena R.    44/50  09:01 |
| Level 5                      |
|  1  Karthik S.  19/20  07:40 |
| Not taken yet (12) [Remind]  |
|  Ravi M. · Level 2           |
+------------------------------+
```

### A-13 · Promote
```
+------------------------------+
| Promote                      |
| Marks [>= 40] Tests [2 v]    |
| Level [L2 v]                 |
|------------------------------|
| [x] Asha K.  L2  avg 46/50   |
| [x] Meena R. L2  avg 44/50   |
| [ ] Ravi M.  L2  avg 31/50   |
| [ Promote 2 students ]       |
| Notification log           > |
+------------------------------+
Dialog: "Move these 2 to Level 3?" list + reason + [Promote]
```

### A-16 · Register for a competition
```
+------------------------------+
| < Winter Cup · 22 Dec        |
| ₹150 a student · 38 seats    |
| Slot for all [10-11 am v]    |
| (All)(L1)(L2)...             |
| [x] Asha K.  L2  10-11 am  > |
| [x] Meena R. L2  10-11 am  > |
| [-] Ravi M.  L1  registered  |
|------------------------------|
| 2 students · ₹300            |
| [ Pay now ]  [ Pay later ]   |
+------------------------------+
Pay later: unpaid entries are removed when the first slot opens.
```

## 5. Backend changes this needs (ask before any migration)

- `assessments.question_counts` per level (today one set for every level).
- `assessments.ends_at`, auto-close at the end time, auto-submit after a student's minutes.
- Credit **hold** at Send and return on close; add/remove students after Send.
- Academy routes (none exist yet): login, password reset, home summary, students CRUD + approve + send login again, assessments, results, promote, plan payments, competition registrations (M10 already sketches `/api/academy/competitions/...`).
- Messages to parents for Send and Remind (WhatsApp / email).

## 6. Still open (fog)

- Push notifications, weak internet, Tamil.
- Academy details edit: which fields the academy may change itself.
- Notification log contents on Promote.
- Level name: the level guides say "Z Level"; the app uses **Pre-level** (Obsidian note, glossary).
- Academy username: email (code today) vs phone (still to discuss, Dec 12).
