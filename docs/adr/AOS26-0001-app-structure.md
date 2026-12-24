AOS26

# ADR 0001: The Academy app follows Flutter's Compass sample layout

Date: 19 Dec 2026. Status: accepted.

## Context

The Academy app will grow to about 20 screens (tickets #4 to #24). Akash asked for a professionally structured app, with folders and modules like a well-known Flutter codebase, so new screens land in a predictable place.

## Decision

Follow the layout and patterns of Flutter's own architecture guide and its Compass sample app (https://docs.flutter.dev/app-architecture/case-study, https://github.com/flutter/samples/tree/main/compass_app):

```
aos_academy_app/
  lib/
    config/        dependencies.dart (provider wiring), environment.dart (API address)
    routing/       routes.dart (names), router.dart (screens opened by name)
    domain/models/ app data types (Academy, Student, ...)
    data/
      services/      talk to the outside world: api/ (HTTP client, error type, api models),
                     token storage, external links
      repositories/  the app's data for view models, one folder per area (auth/, students/, ...); Profile lives in auth/
    ui/
      core/          shared UI helpers (command_api_error.dart, action_outcome.dart)
      core/themes/   the ONE theme file (AD-19)
      core/ui/       widgets shared by several screens
      <feature>/view_models/  one view model per screen
      <feature>/widgets/      <feature>_screen.dart and its parts
    utils/         result.dart (Result), command.dart (Command), small helpers
    main.dart              production backend
    main_development.dart  backend on this PC (port 4000)
  test/            same folders as lib/
  testing/         fakes and test data shared by tests (fakes/services, models)
```

Rules:

- Views only talk to their view model. View models only talk to repositories. Repositories talk to services, and share one `AcademyChanges` for cross-area refresh (see the second amendment). `PaymentViewModel` runs the `Timer.periodic` polling loop against `PaymentsRepository.getPayment`, which tells `AcademyChanges` when a payment settles.
- Calls that can fail return `Result<T>` (`Ok` or `Failure`), never throw to the screen.
- A screen action is a `Command0` or `Command1` on its view model, so running and error states come from the command.
- Dependencies come from `package:provider` (`config/dependencies.dart`). Widget tests build the app on the fakes in `testing/fakes/services/` (`testing/app.dart`), which is seam 2 from the spec. `FakeApiClient` extends the real `ApiClient` over a JSON-speaking `http.Client` (split into domain `part` files) so every test exercises real URL building, `ApiSession` handling, error envelope parsing, and every model's `fromJson`.
- Imports use `package:material_ui` (the app was created after the Material decoupling). Plain logic uses `package:flutter/foundation.dart`.

## Amendment, 23 Dec 2026: no repository interfaces

Each repository is one class, not an abstract interface plus a `Remote` implementation as in Compass. The app has one backend, and tests swap the services underneath (seam 2), so the interface never had a second adapter. Add one back only when a second implementation really exists.

## Amendment, 23 Dec 2026: actions name the facts they change

Repositories no longer listen to each other. Each repository action names the facts it makes out of date (`Fact` in `data/repositories/academy_changes.dart`), and each repository says which facts its screens show. The old wiring was spread over three constructors, and four missing links left screens showing old data.

## What we did not copy

- `go_router`: Compass uses it, but at the time of writing it still built pages with the in-SDK Material library, which mixes badly with `material_ui`. The app uses a small `onGenerateRoute` in `routing/router.dart` instead, and the first screen is chosen by the login state (`ui/startup/widgets/auth_gate.dart`). Revisit once go_router moves to `material_ui`.
- `freezed` and `json_serializable`: the models are small; `fromJson` is written by hand.

## Consequences

- Every new ticket adds `domain/models/`, a repository (one concrete class), adds handlers to the matching `testing/fakes/services/fake_api_*.dart` part file, then `ui/<feature>/` with a view model and widgets, and tests under the matching `test/` folders.

## Amendment, 25 Dec 2026: the fake server is checked against the real one

`testing/server_examples.json` holds real answers of the server. It is a copy of `back/src/__tests__/academy-app-examples.json` in the AOS26 repo, where a test checks it against the real server. `test/data/services/api/server_examples_test.dart` checks that the models read every example and that the fake server answers with the same keys and kinds of values. A changed server answer changes the examples first. Nothing compares the two copies, so copy the file in the same change. The Student app does the same.
