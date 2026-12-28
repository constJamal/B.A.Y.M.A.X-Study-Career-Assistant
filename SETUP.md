# Run BAYMAX without Android Studio

The app is Flutter. The learning agent is a separate Python/FastAPI service using LangGraph. Supabase remains the optional sign-in provider. A local workspace opens without Supabase configuration, so notes and the planner can be used immediately.

## 1. Start the agent API

Use Python 3.11+ in `backend/`:

```powershell
python -m venv .venv
.venv\Scripts\python -m pip install -r requirements.lock.txt
Copy-Item .env.example .env
.venv\Scripts\python -m uvicorn app.main:app --host 127.0.0.1 --port 8000
```

The `.env` file belongs at **`backend/.env`**, next to `requirements.txt`. It is ignored by Git. A placeholder local file is included in the working checkout, not in the repository.

Start with `DEMO_MODE=true`: this runs the actual LangGraph routing/retrieval/review pipeline with explicitly labeled sample responses. It never calls a model.

For live AI, edit `backend/.env`:

```dotenv
OPENAI_API_KEY=your_new_key_here
OPENAI_MODEL=gpt-4.1-mini
OPENAI_BASE_URL=https://api.openai.com/v1
DEMO_MODE=false
```

Restart the API after changing `.env`. For another OpenAI-compatible provider, use that provider's base URL and model ID. Model keys stay on the server; they must not be compiled into Flutter or committed to GitHub. Model usage can incur provider charges.

The four workflows are **Understand**, **Make a plan**, **Self-check**, and **Find direction**. LangGraph routes the selected mode through context retrieval, a specialist response, and validation. Plan suggestions respect a daily minute budget and only enter the planner when approved in the app. Saved notes use keyword retrieval, not an embedding/vector database. The visible trace describes workflow stages, not private model reasoning.

## 2. Run Flutter in a browser

Install the official Flutter SDK. Android Studio is not needed for this:

```powershell
flutter pub get
Copy-Item config/app.example.json config/app.local.json
flutter run -d web-server --web-hostname 127.0.0.1 --web-port 8080 --dart-define-from-file=config/app.local.json
```

Open `http://127.0.0.1:8080`. Default API address: `http://127.0.0.1:8000`. Use **Workspace settings → Save & test connection** to verify it.

## 3. Enable Supabase sign-in

Put the project URL and **public anon/publishable key** in `config/app.local.json`:

```json
{
  "API_BASE_URL": "https://your-baymax-api.example.com",
  "SUPABASE_URL": "https://your-project.supabase.co",
  "SUPABASE_ANON_KEY": "your-public-anon-key"
}
```

Never use a Supabase service-role key in the app. Rebuild after changing compile-time configuration. The app supports email/password sign-in and account creation, including the email-confirmation state. The backend verifies Supabase access tokens when `REQUIRE_AUTH=true`.

Local device data is separated by signed-in user. Notes and plans are stored on the current device; this version does not claim cross-device plan synchronization. Reference notes and conversation history sent to the agent are stored in SQLite on the backend. They are transmitted to your configured model provider in live mode. Workspaces use scoped opaque access tokens in addition to Supabase ownership checks. Do not use sensitive material in an untrusted deployment.

## 4. Build an Android APK

You need Java, Android command-line SDK/build tools, and accepted SDK licenses. The IDE is optional.

```powershell
flutter doctor -v
flutter test
flutter analyze
flutter build apk --release --dart-define-from-file=config/app.local.json
```

Output: `build/app/outputs/flutter-apk/app-release.apk`.

The current release configuration retains **debug signing for a clearly labeled evaluation APK**. It is installable, but it is not a Play Store production release. Configure your own private upload key and release signing before a production distribution; keep the keystore and passwords outside Git. Changing signing keys later prevents in-place updates of an existing installation. CI preview builds may use a different debug key; export your workspace before uninstalling an older preview.

Without configured public Supabase settings, the preview APK opens a local workspace. Without an HTTPS-hosted API and server-side model key, it does not provide live AI on other people's phones. The backend address can be changed under Workspace settings. Release APKs use HTTPS for networking; localhost development through an emulator should use a debug build and `http://10.0.2.2:8000`.

## 5. Host the API

Deploy `backend/` to a Python container/VPS service, with a persistent writable disk for `DATABASE_PATH`. The optional `Dockerfile` runs on port 8000. Configure:

- `DEMO_MODE=false`, model key/model/base URL.
- `REQUIRE_AUTH=true`, `SUPABASE_URL`, and `SUPABASE_ANON_KEY` before allowing public live-model use.
- `CORS_ORIGINS` as a JSON array of your exact Flutter web origins.
- HTTPS, persistent disk/backups, and appropriate access/rate limits for your users.

Unauthenticated live-model mode is restricted to loopback requests. The app is not a hosted service merely because the APK is on GitHub. The static portfolio remains on Vercel; it cannot host this long-running SQLite service as-is.

## Tests

```powershell
flutter analyze
flutter test
cd backend
.venv\Scripts\python -m pytest -q
```

Tests cover note/workspace isolation, retrieval, graph routing, budget validation, closed authentication, Flutter persistence, task approval, and notebook/planner UI flows. Live provider behavior requires your key and remains a separate integration check.

## Earlier version

Original screens, services, generated models, and unused desktop project folders are preserved in `legacy/`. They are not imported or analyzed by the new entry point. Historical architecture and edge-function documents under `legacy/docs/` describe the earlier implementation; `README.md` and this guide describe version 2.
