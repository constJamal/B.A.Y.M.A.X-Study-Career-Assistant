# BAYMAX

A focused student workspace built with Flutter and a separate LangGraph learning API.

## What is new in version 2

- A responsive desk for tutoring, study planning, self-checks, and career questions.
- A local planner with editable sessions, completion tracking, and explicit approval of AI-proposed tasks.
- A notebook whose matching references can be retrieved and cited by the assistant.
- Response history, follow-up conversations, and Markdown export of plans and notes.
- A real LangGraph workflow: understand → retrieve → selected specialist → review.
- A FastAPI boundary that keeps provider credentials off the device. SQLite persists server workspaces and conversations.
- Optional Supabase email/password sign-in; device-only use works without cloud settings.
- Explicit preview mode, clear connection errors, scoped workspace access, and automated backend/Flutter tests.

## Try it

Android preview builds are published under [Releases](https://github.com/constJamal/B.A.Y.M.A.X-Study-Career-Assistant/releases). Read each release’s status: a local-workspace APK does not include a hosted AI service or a provider key.

See **[SETUP.md](SETUP.md)** for the exact API key location, browser-based development without Android Studio, Supabase configuration, APK builds, and deployment. Model keys belong in `backend/.env`, never in Flutter configuration.

## Architecture

```text
Flutter: desk · planner · notebook · history
            │ HTTPS / scoped workspace
            ▼
FastAPI ── Supabase token verification (when enabled)
            │
            ▼
LangGraph: understand → retrieve notes → tutor / plan / quiz / career → review
            │                             │
            │                             └── OpenAI-compatible model
            └── SQLite: notes, conversations, run results
```

Note retrieval is keyword-based. There is no claim of live web research or autonomous execution outside the app. Plans remain suggestions until approved.

## Validation

Run `flutter analyze`, `flutter test`, and `python -m pytest -q` in `backend/` with its environment active. Provider calls must be checked separately after supplying a key. Legacy source is preserved in `legacy/`; older root documents refer to that prior implementation.
