# ImuniKu – Child Immunization Tracker

![.NET](https://img.shields.io/badge/.NET-10-512BD4?logo=dotnet&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-Dart-02569B?logo=flutter&logoColor=white)
![SQL Server](https://img.shields.io/badge/SQL%20Server-T--SQL-CC2927?logo=microsoftsqlserver&logoColor=white)
![Tests](https://img.shields.io/badge/xUnit-7%20passing-brightgreen)

A full-stack app that helps parents keep track of their children's routine immunizations.
A parent registers, adds a child, and gets an immunization schedule generated automatically from
the child's date of birth, following the Kemenkes (Indonesian Ministry of Health) routine schedule.
Schedules can be marked as completed or postponed, and overdue ones are flagged automatically.

> **Context.** ImuniKu started as a UI/UX course project at Institut Teknologi Del (6-member team:
> user interviews, a survey, competitor analysis, a 25+ screen Figma prototype, usability testing
> with 13 users). This repository is the working full-stack implementation of that design, built
> individually by me as a software engineering project.

## Contents
- [Features](#features)
- [Architecture](#architecture)
- [Tech stack](#tech-stack)
- [Repository structure](#repository-structure)
- [Getting started](#getting-started)
- [API reference](#api-reference)
- [Database design](#database-design)
- [Business rules](#business-rules)
- [Testing](#testing)
- [Security](#security)
- [Current limitations](#current-limitations)
- [Roadmap](#roadmap)
- [Development notes](#development-notes)
- [Author](#author)

## Features
- Register and log in with email and password (JWT).
- Add and switch between multiple children per account.
- Automatic schedule generation from the date of birth.
- Schedule statuses: **MENDATANG** (upcoming), **SELESAI** (completed), **TERTUNDA** (postponed),
  **TERLEWAT** (missed).
- Mark a vaccine as completed or postpone it to a new date, with validation.
- Completeness report (percentage and counts per status).
- Home screen with the next vaccine, progress bar, and upcoming schedules.
- Background service that flags overdue schedules and produces reminders.

## Architecture

```
┌──────────────────────┐   HTTPS/JSON + JWT   ┌─────────────────────────────┐        ┌──────────────────┐
│  Flutter app         │ ───────────────────► │  ASP.NET Core Web API       │ ─────► │  SQL Server      │
│  MVVM + Provider     │                      │  Controllers → Services     │ Dapper │  tables, stored  │
│  views / viewmodels  │ ◄─────────────────── │  ScheduleEngine (pure rules)│        │  procedures,     │
│  repository / client │                      │  ReminderService (background)│       │  trigger, view   │
└──────────────────────┘                      └─────────────────────────────┘        └──────────────────┘
```

- **Flutter client:** `views/` (UI) → `viewmodels/` (state, `ChangeNotifier`) →
  `services/repository.dart` → `services/api_client.dart` (HTTP and JWT handling).
- **API:** thin controllers; schedule logic lives in `ScheduleEngine`, a pure static class with no
  database access so it can be unit tested directly. All data access goes through Dapper and
  stored procedures.
- **Database:** schema, stored procedures, a status-log trigger, a completeness view and indexes
  are defined in a single re-runnable script.

## Tech stack
| Layer | Technology |
|---|---|
| Client | Flutter (Dart), Provider, Material 3 |
| API | C#, ASP.NET Core Web API (.NET 10), JWT bearer authentication, Swagger |
| Data access | Dapper, stored procedures |
| Database | Microsoft SQL Server (T-SQL) |
| Tests | xUnit |
| Design | Figma (prototype and design tokens used for the app theme) |

## Repository structure
```
imuniku-fullstack/
├── database/
│   ├── 01_imunikudb_setup.sql      # schema, seed data, procedures, trigger, view, indexes
│   └── 02_verify.sql               # checks that the setup worked
├── src/Imuniku.Api/
│   ├── Controllers/                # Auth, Children, Schedules
│   ├── Services/                   # ScheduleEngine, ReminderService, Security (JWT, hashing)
│   ├── Data/                       # Dapper repositories
│   ├── Models/                     # request/response models
│   └── Program.cs                  # DI, auth, Swagger, CORS
├── tests/Imuniku.Api.Tests/        # xUnit tests for ScheduleEngine
└── app/                            # Flutter client
    └── lib/
        ├── theme/                  # colors and theme from the Figma design
        ├── models/  services/  viewmodels/  views/
        └── main.dart, config.dart
```

## Getting started

### Prerequisites
- SQL Server (Express is enough) and SQL Server Management Studio
- .NET SDK 10
- Flutter SDK (the app is currently run on Chrome)

### 1. Database
Open `database/01_imunikudb_setup.sql` in SSMS and run it. It is safe to run again. Then run
`database/02_verify.sql` to confirm the tables, procedures and seed data exist.

### 2. API
Edit `ConnectionStrings:Default` in `src/Imuniku.Api/appsettings.json`, then:

```bash
cd src/Imuniku.Api
dotnet run
```

Swagger UI: http://localhost:5080/swagger

Set your own JWT signing key instead of the development placeholder:

```bash
dotnet user-secrets set "Jwt:Key" "<at least 32 random characters>"
```

> Only one API instance can run at a time (a running instance locks the executable on Windows).

### 3. Flutter app
With the API running:

```bash
cd app
flutter pub get
flutter run -d chrome
```

`lib/config.dart` selects the API address: `http://localhost:5080` on web/desktop and
`http://10.0.2.2:5080` on the Android emulator. See `app/README.md` for details.

### 4. Tests
```bash
dotnet test
```

## API reference
All endpoints except register and login require `Authorization: Bearer <token>`.

| Method | Path | Purpose |
|---|---|---|
| POST | `/api/auth/register` | Create an account |
| POST | `/api/auth/login` | Log in and receive a JWT |
| GET | `/api/children` | List the caller's children |
| POST | `/api/children` | Add a child and generate their schedule |
| GET | `/api/children/{id}/schedules` | Schedule with up-to-date statuses |
| GET | `/api/children/{id}/completeness` | Completion report |
| PUT | `/api/schedules/{id}/complete` | Mark a schedule as completed |
| PUT | `/api/schedules/{id}/reschedule` | Postpone to a new date |

Interactive documentation is available in Swagger when the API is running.

## Database design
Tables: `Users`, `Children`, `Vaccines` (reference data), `Schedules`, `ScheduleStatusLog`.

- **Stored procedures** for every read and write, for example `sp_CreateChild`,
  `sp_InsertSchedule`, `sp_GetSchedules`, `sp_UpdateScheduleStatus`, `sp_GetCompleteness`,
  `sp_MarkOverdue`, `sp_GetDueReminders`.
- **Trigger** `TR_Schedules_StatusLog` records every status change in `ScheduleStatusLog`.
- **View** `vw_ChildCompleteness` backs the completeness report.
- **Indexes** `IX_Schedules_Child_Status_Target`, `IX_Children_UserId` and `IX_Schedules_Reminder`
  support the schedule list, ownership lookups and the reminder query.

## Business rules
Implemented in `ScheduleEngine` and covered by unit tests:
- Target date = date of birth + the vaccine's recommended age in months.
- An upcoming schedule whose date has passed becomes **TERLEWAT**.
- A vaccine cannot be completed twice, completed in the future, or completed before the birth date.
- A completed vaccine cannot be postponed, and the new date cannot be in the past.

The rules were first prototyped in Java (MySQL) and then ported to C#.

## Testing
7 xUnit tests cover schedule generation, status resolution (including the missed state) and the
validation of completion and rescheduling. Run them with `dotnet test`.
The Flutter client and the controllers have no automated tests yet.

## Security
- Passwords are stored as hashes, never in plain text.
- JWT authentication on all data endpoints.
- **Ownership checks:** a parent can only read and change their own children and schedules.
- Server-side validation of all inputs; data access only through parameterized stored procedures.
- The JWT key in `appsettings.json` is a **development placeholder**. Use user-secrets or an
  environment variable for any real deployment.

## Current limitations
Stated honestly so nothing is oversold:
- The Flutter app has been run on **Chrome** only. Android has not been tested yet.
- The **reminder service** marks overdue schedules and logs reminders for vaccines due soon; it does
  not send email or push notifications yet, and has not been tested end to end.
- **Riwayat** (history) and **Faskes** (health facility search) screens are placeholders.
- Login and registration are email and password; the Figma prototype uses phone OTP.
- CORS is open for development only.

## Roadmap
- [ ] Android build and device testing
- [ ] Riwayat screen (completed vaccines) and schedule filters
- [ ] Login, splash and add-child screens styled after the Figma design
- [ ] Real reminder delivery (email or push) and tests for the reminder service
- [ ] Controller integration tests and Flutter widget tests
- [ ] Verify the vaccine ages against the Buku KIA

## Development notes
- **Git history:** one commit per feature (database, API, unit tests, README, Flutter app, UI
  restyle), so the history reflects how the project was built.
- **AI assistance:** I used Claude (Anthropic) as a pair-programming assistant for parts of the
  code and the documentation. I reviewed, ran and tested the result myself. The design, the
  domain rules and the Figma prototype are my team's own work.

## Author
**Ventyola Rohati Napitupulu** – Information Systems, Institut Teknologi Del
[GitHub](https://github.com/VentyolaNapitupulu) ·
[LinkedIn](https://www.linkedin.com/in/ventyola-rohati-napitupulu)