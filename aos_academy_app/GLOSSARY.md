# AOS26 Academy App

Domain glossary for the Academy app used by abacus academies to manage students, assessments, plans, and competitions.

## Competitions

**Competition**:
A scheduled, multi-slot exam event open across academies that an academy can enter its students into.
_Avoid_: Contest, tournament

**Registration**:
A single student's entry into a **Competition** for a chosen hourly slot, either paid or unpaid.
_Avoid_: Enrollment, booking

**Competition Result**:
The released outcome for a paid **Registration** once a **Competition** is in the `results_released` state, consisting of score, level rank, and time taken—or `"Absent"` if the student did not sit the exam.
_Avoid_: Leaderboard entry, scorecard
