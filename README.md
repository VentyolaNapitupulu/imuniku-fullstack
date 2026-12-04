# ImuniKu – Full-Stack Child Immunization App

Flutter mobile client + ASP.NET Core Web API + SQL Server.
Parents register, add their children, and get an automatic immunization schedule
based on the Kemenkes routine schedule.

## Architecture
Flutter (MVVM, Provider, repository) → ASP.NET Core Web API (JWT, validation, ownership checks, schedule rules)
→ SQL Server (schema, stored procedures, trigger, view, indexes), accessed through Dapper.

## Run locally
1. **Database** – open `database/01_imunikudb_setup.sql` in SSMS and run it; `02_verify.sql` checks the result.
2. **API** – edit `ConnectionStrings:Default` in `src/Imuniku.Api/appsettings.json`, then:
   ```
   cd src/Imuniku.Api
   dotnet run
   ```
   Swagger UI: http://localhost:5080/swagger
3. **Tests** – `dotnet test` from the repository root.
4. **App** – see `app/README.md`.

Set a real JWT key outside source control: `dotnet user-secrets set "Jwt:Key" "<32+ chars>"`.

## Main endpoints
| Method | Path | Purpose |
|---|---|---|
| POST | /api/auth/register, /api/auth/login | Account and JWT |
| GET/POST | /api/children | List / add a child (generates the schedule) |
| GET | /api/children/{id}/schedules | Schedule with statuses |
| GET | /api/children/{id}/completeness | Completion report |
| PUT | /api/schedules/{id}/complete, /reschedule | Update a schedule |
