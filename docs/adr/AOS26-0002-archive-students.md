AOS26

# ADR 0002: Students are archived, and only mistake entries are deleted

Date: 20 Dec 2026. Status: accepted.

## Context

Backend migration `014_remove_student_archived_status.sql` (ticket #37) took the `archived` student status out, and "delete vs archive" (OQ-2) was left waiting for the supervisor. Since then the delete guard (D-72) blocks deleting any student with an assessment attempt or a competition registration, so an academy can't remove most real students at all, and every one of them keeps a place in the student limit. Aathi's feedback on 20 Dec 2026: "there is no way to archive the student at all".

## Decision

Bring archive back for students, answering OQ-2 (AD-21):

- An **Archived student** can't log in, doesn't count toward the student limit, can't be picked for new assessments or registrations, and keeps every attempt, promotion and certificate.
- Archiving removes them from open assessments they haven't started (credit back) and withdraws unpaid registrations. It is blocked while they hold a paid registration whose results aren't out.
- Unarchive works only while the academy is under its limit.
- The academy (app) and the Owner (website) archive through the one student lifecycle module (D-72).
- **Delete** stays only for a student with no attempts and no registrations, which is a mistake entry.

## Considered options

- **Delete only (today):** most students can't ever leave, and the limit fills up with children who quit.
- **Delete everyone, keep anonymous results:** breaks past rankings and certificates, and can't be undone.
- **Archive (chosen):** nothing is lost, the place in the limit is freed, and it can be undone.

## Consequences

Someone reading migration 014 will see archive removed and then added back. This ADR is why. Unlike an **Archived academy** (D-77), which changes only the Owner's list, an archived student really can't log in.
