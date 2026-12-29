# Arco Papers App

Flutter client for the Arco Papers AI platform. Web-first UI for staff and customers: AI chat, product catalogue, and quote requests against the Python FastAPI backend.

## What this does

- **Sign in / sign up** — Supabase Auth (email/password).
- **AI assistant** — Chat tab calls `POST /chat` on the deployed API with a per-session `session_id`.
- **Public site** — Home, catalogue, quote list and about pages, open without login.
- **Product catalogue** — Loaded from `GET /catalogue`, with search and filters. Shows no prices.
- **Request a quote** — A multi-item list sent to `POST /quote-requests`, as a guest or signed in. The sales team replies with a price.
- **WhatsApp button** — Shown when `GET /public/config` returns a number (`SALES_WHATSAPP_NUMBER` on the API).
- **Import** — Camera/gallery document upload with GPT-4o extraction and review flow.
- **Ledger** — Transaction history and party balance tracking.

## Stack

| Layer | Technology |
|--------|------------|
| UI | Flutter (Dart 3.10+) |
| State | **Provider** + `ChangeNotifier` (`AuthProvider`, `ChatProvider`) |
| HTTP | Dio |
| Auth | `supabase_flutter` |
| Backend | [arco-papers-api](https://github.com/Awanjee/arco-papers-api) (private repo) on Render |

## Project structure

```
arco-papers-app/lib/
├── main.dart
├── config/supabase_config.dart
├── providers/
│   ├── auth_provider.dart
│   └── chat_provider.dart
├── services/api_service.dart
├── screens/
│   ├── home_screen.dart      # Bottom nav: Chat | Catalogue | Quote
│   ├── catalogue_screen.dart
│   ├── public/               # Home, about, quote list
│   └── auth/
├── models/
├── widgets/
└── theme/app_theme.dart
```

## Prerequisites

- Flutter SDK (see `pubspec.yaml` for Dart `^3.10.8`)
- Supabase project (same as backend)
- Running or deployed `arco-papers-api`

## Configuration

Supabase is injected at build/run time (not committed):

```powershell
flutter run -d chrome `
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co `
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY
```

API base URL is in `lib/services/api_service.dart`:

- Production: `https://arco-papers-api.onrender.com`
- Local: uncomment `http://127.0.0.1:8000` when running Uvicorn locally

Protected routes (`/my/...`, `/admin/...`, `/extract/...`, `/chat`) send the Supabase access token in the `Authorization: Bearer` header.

## Local run

```powershell
cd arco-papers-app
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

For full flows (quote history, orders), run the backend locally or point at Render and ensure `SUPABASE_JWT_SECRET` is set on the API.

## Features by tab

| Tab | Screen | Backend |
|-----|--------|---------|
| Chat | `HomeScreen` → chat tab | `POST /chat` |
| Catalogue | `CatalogueScreen` | `GET /catalogue`, `GET /public/config` |
| Quote list | `QuoteListScreen` | `POST /quote-requests` |

## Planned / not yet in app

- Dedicated payment-status dashboard
- WhatsApp message history in UI

## Related

- Backend: [arco-papers-api](https://github.com/Awanjee/arco-papers-api) (private repo)
