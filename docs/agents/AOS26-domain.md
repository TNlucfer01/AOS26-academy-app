AOS26

# Domain Docs

How the engineering skills should consume this repo's domain documentation when exploring the codebase.

## Before exploring, read these

- **`design/AOS26-11-academy-app.md`**: the Academy app's screens, flows and decisions (AD-1, AD-2, ...). Treat each AD-n like an ADR.
- **`docs/adr/`**: read ADRs that touch the area you're about to work in. These hold app decisions made while building.
- **The backend repo `TNlucfer01/AOS26`**, which this app shares its domain with:
  - `AOS26-GLOSSARY.md`: the agreed meaning of each domain word (academy, student, assessment, competition, level, package, and so on).
  - `design/AOS26-00-overview.md`: the design-phase decisions (D-n). The app's AD-n decisions point to them.
  - Read them with `gh api repos/TNlucfer01/AOS26/contents/<path> --jq .content | base64 -d`, or from a local clone of that repo.
- **`AOS26-GLOSSARY.md`** at this repo's root, if it exists: words used only by the app (screens, gestures, app states). The backend glossary wins where both define a word.

If any of these files don't exist, **proceed silently**. Don't flag their absence; don't suggest creating them upfront. The `/domain-modeling` skill (reached via `/grill-with-docs` and `/improve-codebase-architecture`) creates them lazily when terms or decisions actually get resolved.

## Company naming rule (AOS26)

Every doc written here follows the AOS26 rule from `CLAUDE.md`:

- The app glossary is `AOS26-GLOSSARY.md`, not `GLOSSARY.md` or `CONTEXT.md`.
- ADRs are named `docs/adr/AOS26-0001-<slug>.md`, `AOS26-0002-<slug>.md`, and so on.
- Line 1 of every doc is `AOS26`, before the title.

## File structure

Single-context repo:

```
/
├── AOS26-GLOSSARY.md              ← app-only words (created when needed)
├── design/
│   └── AOS26-11-academy-app.md    ← AD-n decisions from the UI plan
├── docs/adr/
│   ├── AOS26-0001-<slug>.md        ← decisions made while building
│   └── AOS26-0002-<slug>.md
└── aos_academy_app/               ← the Flutter app
```

Shared domain (backend repo `TNlucfer01/AOS26`): `AOS26-GLOSSARY.md` and `design/AOS26-00-overview.md`.

## Use the glossary's vocabulary

When your output names a domain concept (in an issue title, a refactor proposal, a hypothesis, a test name, a widget or class name), use the term as defined in the backend's `AOS26-GLOSSARY.md`. Don't drift to synonyms the glossary explicitly avoids.

If the concept you need isn't in either glossary or the design docs, that's a signal: either you're inventing language the project doesn't use (reconsider) or there's a real gap (note it for `/domain-modeling`). A new word that the backend will also use belongs in the backend glossary, not this repo's.

## Flag decision conflicts

If your output contradicts an existing ADR, an AD-n or a D-n decision, surface it explicitly rather than silently overriding:

> _Contradicts AD-12 (assessment closes at the end time), but worth reopening because…_
