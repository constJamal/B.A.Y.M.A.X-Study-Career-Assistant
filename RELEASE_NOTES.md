# BAYMAX 2.0 — Android workspace preview

Installable Flutter APK built from commit `c338fe6` by the successful Check and build BAYMAX workflow. Backend tests, Flutter analysis, Flutter tests, and Android packaging passed in GitHub Actions. The redesigned web interface was also exercised end to end against the preview LangGraph API.

## In this build

- A redesigned desk, planner, notebook, and response history.
- Local notes, editable study sessions, completion tracking, and Markdown export.
- Review and approve proposed sessions before they enter your planner.
- A configurable API address and optional Supabase sign-in support.
- A separate Python/FastAPI LangGraph API, available in the source repository.

## What to expect after installing

This APK opens a **local device workspace**. It does not contain a provider key, a Supabase project configuration, or a hosted AI service. Planner and notebook features work locally. Agent requests require a reachable HTTPS backend; sign-in requires a build with your Supabase public settings.

Follow [SETUP.md](https://github.com/constJamal/B.A.Y.M.A.X-Study-Career-Assistant/blob/main/SETUP.md) to configure `backend/.env`, run the API in preview/live mode, or make a configured build. Do not paste model keys into the app.

This is a **prerelease evaluation APK**, release-compiled with a debug signing key. It is not a Play Store production release and has not been tested on a physical Android device. Preview builds may need an uninstall before replacing a build signed with a different key; export your notes and plan first. A SHA-256 checksum is provided alongside the APK.
