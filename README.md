# mo7spa — محاسبة

Personal finance and daily-life manager for Android and iOS, built with Flutter. Arabic-first (RTL, Tajawal font), local-first (your data stays on the device), with light and dark themes.

## Screenshots

| Home | More | Stash | Reminders |
|------|------|-------|-----------|
| <img src="docs/screenshots/home.png" width="200"> | <img src="docs/screenshots/more.png" width="200"> | <img src="docs/screenshots/stash.png" width="200"> | <img src="docs/screenshots/reminders.png" width="200"> |

Dark theme shown, on a fresh install with no data.

## Features

### Money
- **Accounts and transactions**: multiple accounts, income / expense / transfer, filters by date, type, account and category, quick-add screen.
- **Categories**: custom categories, plus a choice of which ones appear in the home-screen widget.
- **Budgets**: a monthly limit per category with an alert when you get close.
- **Analysis**: spending and income charts and trends (`fl_chart`).
- **People**: track what you owe and what is owed to you.
- **Loans**: installments and collections.
- **Gameya (جمعيات)**: rotating savings circles.
- **Savings pools**: separate boxes for saving.

### Goals and reminders
- **Goals**: money goals evaluated automatically from your transactions, plus daily habits with streaks.
- **Calendar view** for goals, with reminders and one-off items.
- **Reminders**: local notifications, recurring reminders that can record an expense.

### Stash (حاجاتي فين؟)
A chat where you tell the app where you put things and ask where they are. It also answers money questions such as "صرفت كام الشهر ده؟". It works fully offline with built-in parsers, and supports voice input.

### Vault
Encrypted storage for sensitive notes and entries, behind biometric / device authentication. It stays locked after you leave the app for a while.

### Everything else
- Home-screen **widgets** and app **quick actions**.
- **Backup**: automatic daily copy (last 7 kept), manual JSON export and restore.
- **Data cleanup** tools.
- App lock, dark mode, crash reporting with Sentry.

## Tech stack

| Area | Packages |
|------|----------|
| State | `flutter_bloc`, `equatable` |
| DI | `get_it` |
| Storage | `hive_ce`, `flutter_secure_storage` |
| Security | `local_auth`, `cryptography` |
| Charts | `fl_chart` |
| Platform | `home_widget`, `quick_actions`, `flutter_local_notifications`, `speech_to_text`, `share_plus`, `file_picker`, `image_picker` |
| Monitoring | `sentry_flutter` |

## Project structure

```
lib/
├── core/        # theme, router, shell, services, localization, shared widgets
├── features/
│   ├── accounting/   # accounts, transactions, categories, analysis,
│   │                 # people, loans, gameya, pools, backup
│   ├── budgets/
│   ├── goals/
│   ├── reminders/
│   ├── stash/
│   └── vault/
└── shared/
```

Each feature is split into `data/` (models, repositories) and `presentation/` (blocs/cubits, screens, widgets).

## Getting started

Requirements: Flutter with Dart SDK `^3.8.1`.

```bash
git clone https://github.com/OmarMahmoud-alam/mo7spa.git
cd mo7spa
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Sentry upload is configured through a local `sentry.properties` (git-ignored); the app runs without it.

```bash
flutter test
```

## Roadmap

Ideas that are not committed yet are listed in [docs/future_ideas.md](docs/future_ideas.md).
