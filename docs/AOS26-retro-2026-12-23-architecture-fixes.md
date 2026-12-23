AOS26

# Retro: architecture review fixes, 23 Dec 2026

Six findings from the architecture review, one PR each.

## What went well
- Checking the review against the code first: the server already sent numeric marks, so promotion needed no new marks field.
- Model tests (promotion, picker, payments, student page) cover rules that only widget tests reached before.

## What went wrong
- An unused import failed CI on the student picker PR. `flutter analyze` was not run before pushing.
- The ADR asked for a repository interface that never had a second implementation.

## To add
- Run `flutter analyze` before every push (`tool/check.ps1 -SkipTests` does it on Windows).

## Still open
- The ended-plan refusal and the assessment, plan and competition fakes still copy server rules.
- A promotion is paired with its certificate by title; the server could send the certificate's id on the level change.
- "Open the payment screen" is still a route push in five screens.
