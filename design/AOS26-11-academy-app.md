AOS26

# 11 · Academy app: screens, flows and wireframes

> **What this is:** the UI plan for the **Academy app** (Flutter, phone, portrait), agreed with Aathi on 2026-12-14 in a Wayfinder session. It is the input for `/to-spec`. Nothing here is built yet.
> **Sources:** Obsidian notes `MT-AB-Academy.md` and `MT-AB-A-studentpage.md` (D-14), the step files 00 to 10, the glossary, and the backend as it is on `main`.
> **Not in this file:** the Student app, the Flutter code, reports, teacher logins, batches (future idea in the Obsidian note).

## 1. Decisions (AD-n = Academy app decision)

| ID | Decision |
|----|----------|
| AD-1 | **Login:** one login per academy (the owner). Email + password. "Forgot password" emails a reset link. The app stays logged in until **Log out**. 5 wrong passwords pause login for 15 minutes (D-27). No sign-up in the app. |
| AD-2 | **Navigation:** 5 bottom tabs: **Home, Students, Assessments, Competitions, Promote**. A **profile icon** on every tab opens Profile (plan and payments, academy details, change password, help, log out). |
| AD-3 | **Lists on a phone:** flat list rows with dividers (name on top, facts under it), filters above, tap a row for its page. *Students and Promote rows show the name only; level and status are filters (AD-42).* The website's "data tables, never cards" rule stays for the website. |
| AD-4 | **Blocked states:** **Expired** = a banner on every tab with the end date and **Renew**; blocked buttons stay visible and a tap explains why and offers Renew (the server sends the reason). **Login paused** = the login screen shows the owner's reason and a WhatsApp Markitech link. **Not paid yet** never reaches the app (no login). |
| AD-5 | **Payments:** a Razorpay **payment link** opened over the app. On return the app shows "Waiting for payment", then "Paid" when the webhook settles it. In-app checkout can come later. **Changed 26 Dec 2026:** the app opens Razorpay's checkout itself (`razorpay_flutter`), because the browser didn't come back to the app. A link is only opened for a payment that already has one. |
| AD-6 | **Home:** header (logo, academy name, profile icon); plan warning from 7 days before the end (becomes the expired banner after); tiles: students used / limit, credits left, plan end date; **Needs you** (waiting approval, unpaid competition entries); **last test graph** and **top student per level**; recent assessments (running now first) with took count and average; quick buttons **Add student**, **New assessment**. |
| AD-7 | **Students:** Add form has **Add and send login** (approves now) and **Save for later** (Waiting approval, still counts toward the limit). Press and hold to select many, then one **Change level** with one reason. |
| AD-8 | **Student page** (from Students or from results): header with all details, **growth graph** (accuracy and time), marks table (test, date, level, marks, time). Actions: Edit, Change level (reason, saved as a Promotion), **Send login again** (new password), Delete (type the name; can't be undone). Certificates made after a promotion (D-7) show here. Tapping a marks row to see the paper = version 2. *Redesigned by AD-24; tapping a test now opens Attempt review (AD-22).* |
| AD-9 | **Delete guard:** a student with a paid competition registration whose results aren't out can't be deleted; Delete explains why (D-65). Deleting withdraws their unpaid registrations. |
| AD-10 | **New assessment** = 4 steps: 1 details (name, **one time limit** for everyone, default 10 min, **end date and time**), 2 students, 3 **question counts per level**, 4 review and Send. |
| AD-11 | **Counts per level:** each level in the assessment gets its own add/sub, multiply, divide counts, prefilled from the level's usual mix and editable. Levels without multiply or divide don't show those boxes. |
| AD-12 | **End time:** the assessment closes by itself at the end time. The academy can **Close early** or **move the end time** while it's open. A student who started before the end keeps their full minutes, then is auto-submitted. |
| AD-13 | **Credits:** Send is **blocked** when credits left < students picked; the review says how many are missing and offers **Remove students** or **Buy add-on**. Credits are **held at Send** and unused ones come back when it ends. |
| AD-14 | **After Send:** students can be added until the end (holds more credits); students who haven't started can be removed (credit comes back). Send messages each parent (WhatsApp / email) with the test name, end time and a link into the Student app. *Now sent in-app (AD-20).* |
| AD-15 | **Results:** grouped **by level**, sorted by marks, **"Rank in Level 2"**. Row: rank, name, marks (46/50), time. Students see their marks on submit (no release step). A **Not taken yet** group at the bottom with one **Remind** button (messages those parents). *Remind is now in-app (AD-20) and asks first, here and on Home (UX fix 21, 2 Jan 2027); the page is redesigned by AD-23.* |
| AD-16 | **Promote tab** (Obsidian note): every student in a list; filters marks, test (several), level (one). Tick students, **Promote** opens a dialog listing them to confirm, each moves up one level with a reason. Plus a **notification log**. The system never promotes on its own (D-6). *The log moves to Profile → Messages sent, and the tests filter becomes a searchable picker (AD-25).* |
| AD-17 | **Plan and payments** (profile): package, end date, students used / limit, credits left + history; **Renew** (1, 3, 6 or 12 months, price × months + 18% GST, days left carry over, credits left end, so early renewal warns "Your 340 credits left will end"); **Change package** (new limits now, end date stays; a smaller limit than current students warns that adding is blocked until under it); **Buy add-on**; payments list. |
| AD-18 | **Competitions:** fee **per competition** set by the owner; at ₹0 the app skips the payment step. Register = tick students (level filter, already registered greyed), one slot for all (9 am to 9 pm, one hour each) with a per-student change, review fee × count, **Pay now** or **Pay later** (until the first slot opens; unpaid are then deleted, D-53, D-56). Move slot / withdraw unpaid until registration closes (D-62, D-66, D-67); the UI intentionally keeps Move slot and unpaid Withdraw clickable after registration closes so tapping them surfaces the server's explanation. Works with an expired plan (D-64). |
| AD-19 | **Theme:** the app uses the website's colour roles (`front/src/tokens.css` in `TNlucfer01/AOS26`): Markitech blue `#1B4DB1` for main buttons, links and the active tab, navy, a gold accent used sparingly, and the same text, success, warning and danger colours. **Inter** font, **light theme only** (D-45), 8 px corners, 48 px tall buttons. All of it lives in **one Flutter theme file**; screens use the roles and text styles, never raw colours or font sizes, so a brand change is one edit (D-42, D-43). Chosen 2026-12-18. |
| AD-20 | **Reminders to families go in-app** (agreed with Aathi 2026-12-20). Every Reminder from the academy to a student's family (assessment sent, Remind, level changed and certificate, competition registration and slot) is sent **in-app**: pushed to the Student app with Firebase Cloud Messaging and kept in its inbox. Only the **Student login** (Add and send login, Send login again) still goes by email and WhatsApp, because a family without the app can't get a push. There is no email fallback. The switch is immediate, since nothing is live yet. Plan, payment and expiry Reminders go to the academy owner and stay on email. Building the Student app's inbox and push is its own ticket. |
| AD-21 | **Archive a student** (answers OQ-2; see ADR AOS26-0002). An **Archived student** can't log in ("Your academy has archived this login. Please contact your academy."), doesn't count toward the student limit, is hidden from Students (except under an **Archived** chip), Promote, New assessment and Register, and keeps all attempts, promotions and certificates. Archiving removes them from open assessments they haven't started (the credit comes back) and withdraws unpaid registrations. It is **blocked** while they hold a paid registration whose results aren't out (same reason style as AD-9). **Unarchive** works only while the academy is under its limit. The academy (here) and the Owner (website) both archive through the student lifecycle module (D-72). **Delete** stays, only for a student with no attempts and no registrations. |
| AD-22 | **Attempt review** (new screen A-18). One assessment attempt question by question. Top: marks, accuracy, time, rank in level. **By type**: right out of total for Add/subtract, Multiply and Divide. **Every question**: the sum, the student's answer, the right answer, right / wrong / skipped, and the time spent on it (`answers.time_taken_ms`), with the slowest 3 marked 🐢. Chips: All / Wrong / Skipped. Opened from a test on the student page and from a student on the assessment page: the same screen both ways. Assessments only; competition attempts are later. |
| AD-23 | **Assessment page redesign** (A-12). Header (status, end time, Close / Move end time), tiles (took X of Y, average, highest, average time), **Hardest questions** per level (the questions most students got wrong; every student at a level gets the same questions), results by level (tap a row for Attempt review), Not taken yet + Remind. Tapping a hardest question opens a sheet with the sum, the right answer, and who got it wrong with what they answered. |
| AD-24 | **Student page redesign** (A-09). Header card (name, roll no, level, status, parent, phone), 4 tiles (tests taken, average marks, average accuracy, last test), growth graph, **Tests** (tap for Attempt review), **Level history** (promotions and certificates), **Messages sent** to this family. The ⋮ menu has Edit, Change level, Send login again, Archive / Unarchive, Delete. |
| AD-25 | **Promote changes** (A-13). The notification log leaves Promote and becomes **Messages sent** under Profile (A-19, the screen titled "Messages to families" today, ticket #21), with search. The tests filter opens a **test picker** (A-20): a sheet with a search box, newest first with dates, tick several, and a **Last 3 tests** shortcut on top. |
| AD-26 | **Search on every list.** One shared search box sits at the top of each list with rows: Students, Assessments, Assessment results, Promote, Competitions, Competition registrations, Register students, New assessment step 2, Payments, Messages sent. It matches student name and roll no, or the test / competition name on lists of those. |
| AD-27 | **Logo on Home** is a bug fix, not a design change: the header must show the academy's logo when the Owner has set one (AD-6). |
| AD-28 | **No sharing, no Promote on results** (owner, 23 Dec 2026). No Share button or share-as-text on any screen, and Assessment results offers no Promote ("80% or more"). Promote stays on Students. Replaces the Share and Promote parts of earlier screens and mockups. |
| AD-29 | **No certificates for now** (owner, 23 Dec 2026). No certificate shows anywhere in the app; Level history lists promotions only. To come back later. The server still records certificates. |
| AD-30 | **Phone alerts to the academy** (spec #184, 25 Dec 2026). Plan and limit Reminders go as a Phone alert as well as by email; Competition news (registration opened, unpaid entries the day before the exam, results out) goes only as a Phone alert. Pressing one opens Plan, the Competition or its results. The phone registers after login; Log out and a paused login stop its alerts. An alert is a bonus: the news is always in the app, and nothing extra shows while the app is open. The server's rules are D-88. |
| AD-31 | **Many students from an Excel file, and Approve all** (spec #198, 27 Dec 2026). Add student and the empty Students list open Import from Excel: the template, then the academy's .xlsx file. The app shows how many students are ready, which rows to fix and why, and which are already there, before anything is saved. The good rows are added with their logins, or saved as Waiting approval. Students, narrowed to Waiting approval, has Approve all. Logins go out 5 at a time with the screen open; if it closes or the internet drops, the rest stay Waiting approval. At the end the app names the parents whose email did not go. The server's rules are D-90. |
| AD-32 | **Download receipt** (owner, 29 Dec 2026). A paid payment has Download receipt, on its details in Plan and payments and on the Paid screen. It is a one-page PDF, the same receipt Markitech prints. **Changed the same day:** the app saves the PDF itself instead of opening the browser, then says so and offers Open receipt. On Android 10 and newer it goes to Downloads; on Android 9 and older the phone's own Save screen asks where. No permission is asked for. A waiting or failed payment has none. It is a file for the academy itself, so AD-28 (no sharing) stays. The server's rules are D-91. |
| AD-33 | **Simple words** (Aathi, 29 Dec 2026). The app uses words a first-time user knows, with no short forms. On screen: **Test** (not Assessment), **Ended** and End test (not Closed, Close), **Registered** and unpaid students (not Entered, entries), **Exam time** (not Slot), **Remove from competition** (not Withdraw), **Inactive**, Make inactive and Make active again (not Archived, Archive, Unarchive), **Buy extras** (not Buy add-on), **Student app** (not In-app), Progress (not Growth). Credits, Plan and package, and Promote and Change level each have one line that explains them. Four number tiles make two rows of two, so their labels are whole words. Code, routes and the glossary's terms keep their names. Older screens and mockups in this file show the earlier words. |
| AD-34 | **New announcement** (#140, server #129, 30 Dec 2026). The Messages tab has New announcement: a text of up to 500 characters, sent to the Student app of all families or one level's. The Send button names who gets it, because it can't be taken back. The row in Messages shows the text, who it went to and how many were delivered. With an ended plan the button is hidden, not blocked by the sheet of AD-4 (the ticket asks so). |
| AD-35 | **Send login asks where it goes** (30 Dec 2026). Send login on a student opens a question with check boxes for Email and WhatsApp, each with the parent's address, like the owner's website. The ways the server really sends on start ticked (WhatsApp today; email too once it is set up), and one with nothing saved can't be ticked. With nothing ticked the login only shows on the screen. Approve, Approve all, Add and send login and the logins after an import have no check boxes: the server picks, and Approve says where the login goes. At the end of many logins the app names the parents whose login went nowhere (AD-31). The server's rules are D-93. |
| AD-36 | **Home points at today** (owner, 29 Dec 2026; server D-95). **Needs you** also lists today's exams ("Winter Cup is today · 3 students at 10:00–11:00", See) and tests that end today with students who haven't taken them (Remind). Under the last test, **Students to check on** lists who missed their last two tests, or whose last two are 15 points or more below the tests before; three show first. The server picks them and words the reason. |
| AD-37 | **Exam day list** (owner, 29 Dec 2026). While a competition's exam is on, its page shows each paid student by exam time: Not open yet, Not started yet, Taking it now, Handed in or Absent. Not started has a call button for the parent. Pull down or Refresh asks again. |
| AD-38 | **Strong and weak sums** (owner, 29 Dec 2026). A student's page, under Progress, shows the accuracy for add and subtract, multiply and divide over the last 5 tests. Skipped sums count as not right, as in the marks. |
| AD-39 | **Student groups** (owner, 29 Dec 2026; server D-96). **Removed from the app's screens on 2 Jan 2027**; the server, `GroupsRepository` and the saved groups stay. As it was: An academy puts students it teaches together in a group, such as "Saturday 4 pm". A student is in one group or none, so taking one from another group moves them, and the app names who moves before it saves. Groups opens from the Students tab: each group with its students and its average for the last 30 days against the 30 days before. Its page lists the students, lowest average first, with Edit and Delete; deleting a group keeps its students, tests and marks. New test and Add students get a Group list beside the level, then Select all; a sent test keeps its students whatever happens to the group. The student page shows the group and changes it. Without groups, or on an older server, those screens look as before. |
| AD-40 | **Less to press** (owner, 1 Jan 2027; server D-107, D-108). A **new test** opens on its review, ready to send: the server's name for it ("Test 15"), every active student picked and the usual questions. **Change** beside each part of the review opens its step. Where something is missing, such as questions for a level, it opens there instead. **Register students** has **Select all shown**, which leaves out the ones already registered. **Approve** in Needs you asks and sends the login on Home. The **reason for a promotion** starts as "Passed the level test", and **Renew** starts on the length taken last time. When a test ends, one **Phone alert** says how many finished and opens its results. On an older server a new test starts empty, as before. |
| AD-41 | **Stay in the app** (Aathi, 2 Jan 2027). Downloads and payments happen in the app. The sample Excel file is saved by the app, as a receipt is (AD-32), instead of opening the browser. Only these leave it: calls, WhatsApp, and Open receipt, which shows the saved PDF in the phone's PDF app. An older payment that has only a link still opens it over the app (AD-5). The app checks refuse new code that opens another app. |
| AD-42 | **UX review** (Aathi, 2 Jan 2027). **Rows on Students and Promote show the name only**: level and status are filters above the list, and the question before a promotion names the levels. **Selecting students** works one way everywhere: square ticks, the action bar at the bottom, search always there. **Amber means it takes money**: Pay is amber and stays at the bottom on Renew, Buy extras and Change package; a package change with nothing to pay has a blue button, and so have Add student and New test. A change that takes credits away asks first, with the credits before and after. **Test results** show the time under the marks (AD-15). **End test** is red in its question. **WhatsApp is the same number** starts ticked on Add student; on Edit student only when the two saved numbers match. **Words wrap, never cut**, up to 2x text size on a 320 px wide phone. The app is for phones; a browser is only for testing. |

## 2. Screen list

| ID | Screen | Tab | Decisions |
|----|--------|-----|-----------|
| A-01 | Login | – | AD-1, AD-4 |
| A-02 | Forgot password | – | AD-1 |
| A-03 | Home | Home | AD-6, AD-36, AD-40 |
| A-04 | Profile | Every tab (icon) | AD-2 |
| A-05 | Plan and payments | Profile | AD-17, AD-5 |
| A-06 | Renew / Change package / Buy add-on | Profile | AD-17, AD-40 |
| A-07 | Students list | Students | AD-3, AD-7 |
| A-08 | Add / Edit student | Students | AD-7 |
| A-09 | Student page | Students | AD-8, AD-9, AD-21, AD-24, AD-38 |
| A-10 | Assessments list | Assessments | AD-3 |
| A-11 | New assessment (4 steps) | Assessments | AD-10 to AD-13, AD-40 |
| A-12 | Assessment page and results | Assessments | AD-12, AD-14, AD-15, AD-23 |
| A-13 | Promote | Promote | AD-16, AD-25, AD-40 |
| A-14 | Competitions list | Competitions | AD-18 |
| A-15 | Competition page (my registrations) | Competitions | AD-18, AD-37 |
| A-16 | Register students | Competitions | AD-18, AD-40 |
| A-17 | Payment waiting / paid | any | AD-5 |
| A-18 | Attempt review | Students, Assessments | AD-22 |
| A-19 | Messages sent | Profile | AD-20, AD-25 |
| A-20 | Test picker (sheet) | Promote | AD-25 |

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
  A[Assessments > New: opens on 4, filled in] --> E
  B[1 Name, time limit, end date and time] --> C[2 Pick students, level filter]
  C --> D[3 Counts per level, prefilled]
  D --> E{4 Credits left >= students?}
  E -- No --> F[Need 24, have 10: Remove students or Buy add-on] --> C
  E -- Change --> B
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
|  Winter Cup is today   [See] |  <- AD-36
|  Weekly 14 ends 8 pm [Remind]|
|  3 waiting approval       >  |
|  5 unpaid competition     >  |
| Last test: Monthly Dec       |
|  [ bar graph by level ]      |
| Students to check on (4)     |  <- AD-36
|  Ravi · Missed the last 2  > |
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
| [All levels · 82 v]          |
| [All students v]             |
|------------------------------|
| Asha K.                    > |
|------------------------------|
| Ravi M.                    > |
+------------------------------+
Press and hold a row to select many (AD-42):
|------------------------------|
| [x] Asha K.                  |
| [ ] Ravi M.                  |
|------------------------------|
| X  1 selected                |
| [Promote] [Change level]     |
+------------------------------+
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
| Strong and weak sums (AD-38) |
|  Add/sub 92%   Multiply 40%  |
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
| Running · ends 18 Dec 8:00 pm|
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
| [x] Asha K.                  |
| [x] Meena R.                 |
| [ ] Ravi M.                  |
|------------------------------|
| X  2 selected                |
| [Promote]                    |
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
| [All levels v]               |
| [x] Asha K.  L2  10-11 am  > |
| [x] Meena R. L2  10-11 am  > |
| [-] Ravi M.  L1  registered  |
|------------------------------|
| 2 students · ₹300            |
| [ Pay now ]  [ Pay later ]   |
+------------------------------+
Pay later: unpaid entries are removed when the first slot opens.
```

## 4b. Wireframes for the 2026-12-20 feedback (AD-20 to AD-27)

### A-09 · Student page (redesign, AD-24)
```
+------------------------------+
| < Students              [:]  |  <- Edit, Change level, Send login
| +--------------------------+ |     again, Archive, Delete
| | Asha K.         Level 2  | |
| | AB10042 · Active         | |
| | Parent S. K. · +91 98xxx | |
| +--------------------------+ |
| +------+------+------+-----+ |
| | 12   | 44/50| 91%  | Dec | |
| | tests| avg  | acc. | last| |
| +------+------+------+-----+ |
| Growth                       |
|  [ accuracy and time graph ] |
| Tests                        |
|  Monthly Dec L2 46/50 08:12 >|  <- opens Attempt review
|  Monthly Nov L1 44/50 09:40 >|
| Level history                |
|  L1 > L2 · 5 Dec · cert     >|
| Messages sent                |
|  Weekly 14 · In-app · Seen   |
|  Remind · In-app · Not seen  |
+------------------------------+
```

### A-18 · Attempt review (new, AD-22)
```
+------------------------------+
| < Asha K. · Weekly 14        |
| 46/50 · 92% · 08:12          |
| Rank 1 in Level 2            |
| Add/sub 18/20   Multiply 4/5 |
| Divide 4/5                   |
| (All 50)(Wrong 4)(Skipped 0) |
|------------------------------|
| 7   45 + 12 - 8   = 49       |
|     answered 49  right  0:06 |
|------------------------------|
| 12  34 x 7        = 238      |
|     answered 228 wrong  0:21 |  <- (slow): one of the slowest 3
|------------------------------|
| 31  96 / 8        = 12       |
|     skipped             0:00 |
+------------------------------+
```

### A-12 · Assessment page (redesign, AD-23)
```
+------------------------------+
| < Weekly 14        [Close]   |
| Running · ends 18 Dec 8:00 pm|
| [ Move end time ]            |
| +------+------+------+-----+ |
| |12/24 |41/50 |48/50 |08:40| |
| | took | avg  | best | time| |
| +------+------+------+-----+ |
| Hardest questions            |
|  L2 Q12  34 x 7  9/14 wrong >|
|  L5 Q3   96 / 8  6/10 wrong >|
| [ Search name or roll no ]   |
| Level 2                      |
|  1  Asha K.     46/50  08:12>|  <- opens Attempt review
|  2  Meena R.    44/50  09:01>|
| Level 5                      |
|  1  Karthik S.  19/20  07:40>|
| Not taken yet (12) [Remind]  |
|  Ravi M. · Level 2           |
+------------------------------+
Sheet on a hardest question:
  L2 Q12 · 34 x 7 = 238 · 9 of 14 wrong
  Ravi M. 228 · Meena R. 228 · Divya S. 2380 ...
```

### A-07 · Students: Archived filter and Archive dialog (AD-21)
```
+------------------------------+
| Students (82)            [+] |
| [ Search name or roll no ]   |
| [All levels · 82 v]          |
| [Archived 4 v]               |
|------------------------------|
| Ravi M.                    > |
+------------------------------+
Archive dialog: "Archive Ravi M.? They can't log in, and one student
  place is freed. Their results and certificates are kept." [Archive]
Blocked: "Ravi M. has a paid place in Winter Cup. You can archive
  them after its results are out."
Unarchive at the limit: "You're at 100 of 100 students. Archive
  someone or buy an add-on first."
```

### A-13 · Promote (AD-25)
```
+------------------------------+
| Promote                      |
| [ Search name or roll no ]   |
| Marks [>= 40]  Tests [2 v]   |  <- Tests opens the test picker
| Level [L2 v]                 |
|------------------------------|
| [x] Asha K.                  |
| [x] Meena R.                 |
| [ ] Ravi M.                  |
|------------------------------|
| X  2 selected                |
| [Promote]                    |
+------------------------------+
```

### A-20 · Test picker (sheet, AD-25)
```
+------------------------------+
| Pick tests            [Done] |
| [ Search test name ]         |
| [ Last 3 tests ]             |
|------------------------------|
| [x] Weekly 14      18 Dec    |
| [x] Monthly Dec    10 Dec    |
| [ ] Weekly 13       4 Dec    |
| [ ] Monthly Nov    10 Nov    |
+------------------------------+
```

### A-19 · Messages sent (Profile, AD-20, AD-25)
```
+------------------------------+
| < Messages sent              |
| [ Search name or test ]      |
|------------------------------|
| Asha K. · Weekly 14 sent     |
| In-app · 18 Dec · Seen       |
|------------------------------|
| Ravi M. · Remind, Weekly 14  |
| In-app · 18 Dec · Not seen   |
|------------------------------|
| Meena R. · Login details     |
| Email · 17 Dec · Sent        |
+------------------------------+
```

## 5. Backend changes this needs (ask before any migration)

- `assessments.question_counts` per level (today one set for every level).
- `assessments.ends_at`, auto-close at the end time, auto-submit after a student's minutes.
- Credit **hold** at Send and return on close; add/remove students after Send.
- Academy routes (none exist yet): login, password reset, home summary, students CRUD + approve + send login again, assessments, results, promote, plan payments, competition registrations (M10 already sketches `/api/academy/competitions/...`).
- Messages to parents for Send and Remind (WhatsApp / email).
- From the 2026-12-20 feedback:
  - **In-app channel** (AD-20): a third transport beside email and WhatsApp (D-73), an inbox the Student app reads, each phone's FCM device token kept with the student's login, a Seen time per message, and the FCM service account key as a Render environment variable (never in the repo).
  - **Archived student** (AD-21): the `archived` status back on `students` (migration 014 took it out), left out of the limit count and the pickers, the archive guard and unarchive in the student lifecycle module (D-72), and a login refusal with its own reason.
  - **Attempt review** (AD-22): a route returning one attempt's questions with `answer_given`, `is_correct` and `time_taken_ms`, and totals by type.
  - **Hardest questions** (AD-23): per level, wrong counts per assessment question, and who answered what.
  - **Search** (AD-26): a `search` parameter on the paged lists that don't have one yet.

## 6. Still open (fog)

- ~~Push notifications~~ (decided in AD-20), weak internet, Tamil.
- Firebase project owner account, and whether iPhone (Apple Developer account, APNs key) is needed at launch: supervisor's call.
- Academy details edit: which fields the academy may change itself.
- ~~Notification log contents on Promote~~ (moved to Messages sent, AD-25).
- Level name: the level guides say "Z Level"; the app uses **Pre-level** (Obsidian note, glossary).
- Academy username: email (code today) vs phone (still to discuss, Dec 12).
