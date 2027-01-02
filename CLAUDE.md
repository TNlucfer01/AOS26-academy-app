AOS26

# Abacus Online: Academy app

The Flutter phone app that academy owners use to run their students, assessments, promotions and competition entries. It talks to the shared Abacus Online backend in `TNlucfer01/AOS26` (local path: `C:\Users\WIN10\Aathi\mt\Abacus-online\AOS26`). Start with the UI plan: `design/AOS26-11-academy-app.md`.

## Company rule: AOS26 on every document
- Every new doc is named `AOS26-<name>.md`, and line 1 inside it is `AOS26`, before the title. `CLAUDE.md` and `README.md` keep their names.
- Commit messages start with `AOS26:`. Branches are named `AOS26-<topic>`.

## App structure
The Flutter project in `aos_academy_app/` follows Flutter's Compass sample layout (data / domain / ui, MVVM with view models, repositories and services, `Result` and `Command`, provider). Put new code where `docs/adr/AOS26-0001-app-structure.md` says, with tests in the matching `test/` folder and fakes in `testing/`.

Checks: see `.github/workflows/AOS26-app-checks.yml` (single source of truth). On Windows PowerShell, from `aos_academy_app/`, run `.\tool\check.ps1 -SkipTests` before every commit (runs architecture guardrails + `flutter analyze`), and `.\tool\check.ps1` for the full suite. During iteration, use targeted `flutter test <path>`, then open a pull request: GitHub runs the full suite there. The pre-push hook runs only the quick checks.

The checks on a pull request don't compile the Android code. When a branch changes `aos_academy_app/android/`, start `AOS26 app APK` (`.github/workflows/AOS26-apk.yml`) on that branch from the Actions tab before merging. Don't start it while main's own build runs: only one runs at a time, and the newer one cancels the other.

## One place for each rule
- Who can be promoted from a list: `lib/domain/models/promotion_candidate.dart`.
- No sharing anywhere in the app, and no Promote on assessment results (AD-28).
- Pay links (open, reopen, poll): `PaymentsRepository`. Showing the payment screen: `lib/ui/core/show_payment.dart`.
- Download receipt (AD-32): `ReceiptButton` over `lib/ui/core/receipt_download.dart` and `PaymentsRepository.downloadReceipt`. The phone saves and opens the PDF in `MainActivity.kt` (`FileSaveService`).
- Buttons an ended plan blocks: `openUnlessPlanEnded` in `lib/ui/core/ui/plan_ended_sheet.dart` (AD-4).
- What an action makes out of date (which screens reload): `lib/data/repositories/academy_changes.dart`. Every new repository action names its facts.
- Buying from a Quote (Renew, Change package, Buy add-on): `lib/ui/core/quote_purchase.dart`. Its one button at the bottom (AD-42): `lib/ui/core/ui/purchase_bar.dart`.
- Picking students (level, search, ticks, Select all): `lib/ui/core/student_picker.dart`. The bar while selecting: `lib/ui/core/ui/selection_bar.dart`. The level filter: `lib/ui/core/ui/level_filter_button.dart`.
- Student groups (AD-39): no screen shows them since 2 Jan 2027. Only the data layer stays (`GroupsRepository`, the `/groups` calls in `ApiClient`).
- Approving many students and sending their logins, a few in each call (Import from Excel, Approve all): `lib/ui/core/login_sender.dart` (AD-31).
- Approving one student (Students, Home): `lib/ui/core/ui/approve_student.dart` over `StudentApproval`.
- Where a student's login goes: the server's `loginChannels` start ticked in `lib/ui/student_page/widgets/send_login_dialog.dart` (AD-35).
- Whose Phone alerts reach this phone: `lib/data/repositories/alerts/alerts_repository.dart`. Which page an alert opens: `Routes.forAlert`.
- Server rules stay on the server. A test scripts the refusal it needs with `api.refuse(...)`; fakes don't work rules out.

## Git notes
- Before starting an umbrella ticket, check `gh pr list` for open sub-issue PRs so wire shapes don't diverge.

## Agent skills

### Issue tracker
Specs and tickets live in GitHub Issues (`TNlucfer01/AOS26-academy-app`), managed with the `gh` CLI. See `docs/agents/AOS26-issue-tracker.md`.

### Triage labels
Default five labels: needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix. See `docs/agents/AOS26-triage-labels.md`.

### Domain docs
Single-context: the AD-n decisions in `design/AOS26-11-academy-app.md`, ADRs in `docs/adr/`, and the shared glossary and D-n decisions in the backend repo. See `docs/agents/AOS26-domain.md`.
