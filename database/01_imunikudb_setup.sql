/* ===========================================================
   ImuniKu - SQL Server setup (run once in SSMS)
   Creates: database, tables, indexes, trigger, view,
            stored procedures, and vaccine seed data.
   Safe to re-run: objects are created only if missing.
   =========================================================== */
IF DB_ID(N'ImuniKuDb') IS NULL
    CREATE DATABASE ImuniKuDb;
GO
USE ImuniKuDb;
GO

/* ---------- Tables ---------- */
IF OBJECT_ID(N'dbo.Users', N'U') IS NULL
CREATE TABLE dbo.Users (
    UserId        INT IDENTITY(1,1) CONSTRAINT PK_Users PRIMARY KEY,
    FullName      NVARCHAR(100) NOT NULL,
    Email         NVARCHAR(150) NOT NULL CONSTRAINT UQ_Users_Email UNIQUE,
    PasswordHash  NVARCHAR(255) NOT NULL,
    CreatedAt     DATETIME2(0)  NOT NULL CONSTRAINT DF_Users_CreatedAt DEFAULT SYSDATETIME()
);
GO
IF OBJECT_ID(N'dbo.Children', N'U') IS NULL
CREATE TABLE dbo.Children (
    ChildId    INT IDENTITY(1,1) CONSTRAINT PK_Children PRIMARY KEY,
    UserId     INT NOT NULL CONSTRAINT FK_Children_Users REFERENCES dbo.Users(UserId),
    FullName   NVARCHAR(100) NOT NULL,
    BirthDate  DATE NOT NULL,
    Gender     CHAR(1) NOT NULL CONSTRAINT CK_Children_Gender CHECK (Gender IN ('L','P')),
    CreatedAt  DATETIME2(0) NOT NULL CONSTRAINT DF_Children_CreatedAt DEFAULT SYSDATETIME()
);
GO
IF OBJECT_ID(N'dbo.Vaccines', N'U') IS NULL
CREATE TABLE dbo.Vaccines (
    VaccineId   INT IDENTITY(1,1) CONSTRAINT PK_Vaccines PRIMARY KEY,
    Code        VARCHAR(20)   NOT NULL CONSTRAINT UQ_Vaccines_Code UNIQUE,
    Name        NVARCHAR(100) NOT NULL,
    Disease     NVARCHAR(200) NOT NULL,
    AgeMonths   INT NOT NULL CONSTRAINT CK_Vaccines_Age CHECK (AgeMonths >= 0),
    Route       NVARCHAR(50)  NOT NULL
);
GO
IF OBJECT_ID(N'dbo.Schedules', N'U') IS NULL
CREATE TABLE dbo.Schedules (
    ScheduleId      INT IDENTITY(1,1) CONSTRAINT PK_Schedules PRIMARY KEY,
    ChildId         INT NOT NULL CONSTRAINT FK_Schedules_Children REFERENCES dbo.Children(ChildId) ON DELETE CASCADE,
    VaccineId       INT NOT NULL CONSTRAINT FK_Schedules_Vaccines REFERENCES dbo.Vaccines(VaccineId),
    TargetDate      DATE NOT NULL,
    Status          VARCHAR(10) NOT NULL CONSTRAINT DF_Schedules_Status DEFAULT 'MENDATANG'
                    CONSTRAINT CK_Schedules_Status CHECK (Status IN ('MENDATANG','SELESAI','TERTUNDA','TERLEWAT')),
    CompletedDate   DATE NULL,
    ReminderSentAt  DATETIME2(0) NULL,
    CONSTRAINT UQ_Schedules_Child_Vaccine UNIQUE (ChildId, VaccineId)
);
GO
IF OBJECT_ID(N'dbo.ScheduleStatusLog', N'U') IS NULL
CREATE TABLE dbo.ScheduleStatusLog (
    LogId       INT IDENTITY(1,1) CONSTRAINT PK_ScheduleStatusLog PRIMARY KEY,
    ScheduleId  INT NOT NULL,
    OldStatus   VARCHAR(10) NOT NULL,
    NewStatus   VARCHAR(10) NOT NULL,
    ChangedAt   DATETIME2(0) NOT NULL CONSTRAINT DF_StatusLog_ChangedAt DEFAULT SYSDATETIME()
);
GO

/* ---------- Indexes ---------- */
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Schedules_Child_Status_Target')
    CREATE INDEX IX_Schedules_Child_Status_Target
        ON dbo.Schedules (ChildId, Status, TargetDate)
        INCLUDE (VaccineId, CompletedDate);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Children_UserId')
    CREATE INDEX IX_Children_UserId ON dbo.Children (UserId);
GO
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE name = N'IX_Schedules_Reminder')
    CREATE INDEX IX_Schedules_Reminder ON dbo.Schedules (TargetDate)
        WHERE Status IN ('MENDATANG','TERTUNDA') AND ReminderSentAt IS NULL;
GO

/* ---------- Trigger: audit every status change ---------- */
CREATE OR ALTER TRIGGER dbo.TR_Schedules_StatusLog
ON dbo.Schedules
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF UPDATE(Status)
        INSERT INTO dbo.ScheduleStatusLog (ScheduleId, OldStatus, NewStatus)
        SELECT d.ScheduleId, d.Status, i.Status
        FROM inserted i
        JOIN deleted d ON d.ScheduleId = i.ScheduleId
        WHERE d.Status <> i.Status;
END
GO

/* ---------- View: completeness report per child ---------- */
CREATE OR ALTER VIEW dbo.vw_ChildCompleteness
AS
SELECT
    c.ChildId,
    c.UserId,
    COUNT(s.ScheduleId)                                             AS TotalVaccines,
    SUM(CASE WHEN s.Status = 'SELESAI'   THEN 1 ELSE 0 END)         AS Completed,
    SUM(CASE WHEN s.Status = 'TERLEWAT'  THEN 1 ELSE 0 END)         AS Missed,
    SUM(CASE WHEN s.Status = 'TERTUNDA'  THEN 1 ELSE 0 END)         AS Postponed,
    SUM(CASE WHEN s.Status = 'MENDATANG' THEN 1 ELSE 0 END)         AS Upcoming,
    CAST(CASE WHEN COUNT(s.ScheduleId) = 0 THEN 0
              ELSE 100.0 * SUM(CASE WHEN s.Status = 'SELESAI' THEN 1 ELSE 0 END) / COUNT(s.ScheduleId)
         END AS DECIMAL(5,1))                                       AS CompletionPercent
FROM dbo.Children c
LEFT JOIN dbo.Schedules s ON s.ChildId = c.ChildId
GROUP BY c.ChildId, c.UserId;
GO

/* ---------- Stored procedures ---------- */
CREATE OR ALTER PROCEDURE dbo.sp_RegisterUser
    @FullName NVARCHAR(100), @Email NVARCHAR(150), @PasswordHash NVARCHAR(255)
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM dbo.Users WHERE Email = @Email)
        THROW 50001, 'Email is already registered.', 1;
    INSERT INTO dbo.Users (FullName, Email, PasswordHash) VALUES (@FullName, @Email, @PasswordHash);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS UserId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetUserByEmail @Email NVARCHAR(150)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT UserId, FullName, Email, PasswordHash FROM dbo.Users WHERE Email = @Email;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetVaccines
AS
BEGIN
    SET NOCOUNT ON;
    SELECT VaccineId, Code, Name, Disease, AgeMonths, Route FROM dbo.Vaccines ORDER BY AgeMonths, VaccineId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_CreateChild
    @UserId INT, @FullName NVARCHAR(100), @BirthDate DATE, @Gender CHAR(1)
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Children (UserId, FullName, BirthDate, Gender)
    VALUES (@UserId, @FullName, @BirthDate, @Gender);
    SELECT CAST(SCOPE_IDENTITY() AS INT) AS ChildId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_InsertSchedule
    @ChildId INT, @VaccineId INT, @TargetDate DATE
AS
BEGIN
    SET NOCOUNT ON;
    INSERT INTO dbo.Schedules (ChildId, VaccineId, TargetDate) VALUES (@ChildId, @VaccineId, @TargetDate);
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetChildren @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ChildId, UserId, FullName, BirthDate, Gender FROM dbo.Children
    WHERE UserId = @UserId ORDER BY FullName;
END
GO

/* Returns a row only if the child belongs to the user (ownership check) */
CREATE OR ALTER PROCEDURE dbo.sp_GetChild @ChildId INT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ChildId, UserId, FullName, BirthDate, Gender FROM dbo.Children
    WHERE ChildId = @ChildId AND UserId = @UserId;
END
GO

/* Marks overdue schedules. @ChildId NULL = all children (used by background job) */
CREATE OR ALTER PROCEDURE dbo.sp_MarkOverdue @ChildId INT = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Schedules
    SET Status = 'TERLEWAT'
    WHERE Status = 'MENDATANG'
      AND TargetDate < CAST(GETDATE() AS DATE)
      AND (@ChildId IS NULL OR ChildId = @ChildId);
    SELECT @@ROWCOUNT AS Affected;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetSchedules @ChildId INT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.ScheduleId, s.ChildId, s.VaccineId, v.Name AS VaccineName, v.Disease,
           s.TargetDate, s.Status, s.CompletedDate
    FROM dbo.Schedules s
    JOIN dbo.Vaccines v ON v.VaccineId = s.VaccineId
    JOIN dbo.Children c ON c.ChildId = s.ChildId
    WHERE s.ChildId = @ChildId AND c.UserId = @UserId
    ORDER BY s.TargetDate, v.VaccineId;
END
GO

/* Ownership enforced in the WHERE clause. Business rules live in the C# API. */
CREATE OR ALTER PROCEDURE dbo.sp_UpdateScheduleStatus
    @ScheduleId INT, @UserId INT, @Status VARCHAR(10),
    @CompletedDate DATE = NULL, @NewTargetDate DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE s
    SET s.Status        = @Status,
        s.CompletedDate = CASE WHEN @Status = 'SELESAI' THEN @CompletedDate ELSE NULL END,
        s.TargetDate    = COALESCE(@NewTargetDate, s.TargetDate),
        s.ReminderSentAt = CASE WHEN @NewTargetDate IS NOT NULL THEN NULL ELSE s.ReminderSentAt END
    FROM dbo.Schedules s
    JOIN dbo.Children c ON c.ChildId = s.ChildId
    WHERE s.ScheduleId = @ScheduleId AND c.UserId = @UserId;
    SELECT @@ROWCOUNT AS Affected;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetSchedule @ScheduleId INT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.ScheduleId, s.ChildId, s.VaccineId, v.Name AS VaccineName, v.Disease,
           s.TargetDate, s.Status, s.CompletedDate
    FROM dbo.Schedules s
    JOIN dbo.Vaccines v ON v.VaccineId = s.VaccineId
    JOIN dbo.Children c ON c.ChildId = s.ChildId
    WHERE s.ScheduleId = @ScheduleId AND c.UserId = @UserId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetCompleteness @ChildId INT, @UserId INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT ChildId, TotalVaccines, Completed, Missed, Postponed, Upcoming, CompletionPercent
    FROM dbo.vw_ChildCompleteness
    WHERE ChildId = @ChildId AND UserId = @UserId;
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_GetDueReminders @DaysAhead INT = 7
AS
BEGIN
    SET NOCOUNT ON;
    SELECT s.ScheduleId, u.Email, u.FullName AS ParentName, c.FullName AS ChildName,
           v.Name AS VaccineName, s.TargetDate
    FROM dbo.Schedules s
    JOIN dbo.Children c ON c.ChildId = s.ChildId
    JOIN dbo.Users u ON u.UserId = c.UserId
    JOIN dbo.Vaccines v ON v.VaccineId = s.VaccineId
    WHERE s.Status IN ('MENDATANG','TERTUNDA')
      AND s.ReminderSentAt IS NULL
      AND s.TargetDate BETWEEN CAST(GETDATE() AS DATE) AND DATEADD(DAY, @DaysAhead, CAST(GETDATE() AS DATE));
END
GO

CREATE OR ALTER PROCEDURE dbo.sp_MarkReminderSent @ScheduleId INT
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE dbo.Schedules SET ReminderSentAt = SYSDATETIME() WHERE ScheduleId = @ScheduleId;
END
GO

/* ---------- Seed: national routine immunization (Kemenkes) ----------
   Source: Kemenkes routine schedule (HB0 <24h; BCG, OPV1 at 1 month;
   2/3/4 months DPT-HB-Hib, OPV, PCV, RV, IPV; MR; boosters 12 and 18 months).
   Please re-check IPV2 (9 months) against your Buku KIA before demo.  */
;WITH src (Code, Name, Disease, AgeMonths, Route) AS (
    SELECT * FROM (VALUES
     ('HB0',   N'Hepatitis B-0',          N'Hepatitis B',                         0,  N'Intramuskular'),
     ('BCG',   N'BCG',                    N'Tuberkulosis',                        1,  N'Intrakutan'),
     ('OPV1',  N'Polio tetes 1 (OPV1)',   N'Polio',                               1,  N'Oral'),
     ('DPT1',  N'DPT-HB-Hib 1',           N'Difteri, Pertusis, Tetanus, Hepatitis B, Hib', 2, N'Intramuskular'),
     ('OPV2',  N'Polio tetes 2 (OPV2)',   N'Polio',                               2,  N'Oral'),
     ('PCV1',  N'PCV 1',                  N'Pneumonia (pneumokokus)',             2,  N'Intramuskular'),
     ('RV1',   N'Rotavirus 1',            N'Diare berat (rotavirus)',             2,  N'Oral'),
     ('DPT2',  N'DPT-HB-Hib 2',           N'Difteri, Pertusis, Tetanus, Hepatitis B, Hib', 3, N'Intramuskular'),
     ('OPV3',  N'Polio tetes 3 (OPV3)',   N'Polio',                               3,  N'Oral'),
     ('PCV2',  N'PCV 2',                  N'Pneumonia (pneumokokus)',             3,  N'Intramuskular'),
     ('RV2',   N'Rotavirus 2',            N'Diare berat (rotavirus)',             3,  N'Oral'),
     ('DPT3',  N'DPT-HB-Hib 3',           N'Difteri, Pertusis, Tetanus, Hepatitis B, Hib', 4, N'Intramuskular'),
     ('OPV4',  N'Polio tetes 4 (OPV4)',   N'Polio',                               4,  N'Oral'),
     ('IPV1',  N'Polio suntik 1 (IPV1)',  N'Polio',                               4,  N'Intramuskular'),
     ('RV3',   N'Rotavirus 3',            N'Diare berat (rotavirus)',             4,  N'Oral'),
     ('MR1',   N'Campak Rubela (MR) 1',   N'Campak dan Rubela',                   9,  N'Subkutan'),
     ('IPV2',  N'Polio suntik 2 (IPV2)',  N'Polio',                               9,  N'Intramuskular'),
     ('PCV3',  N'PCV 3 (booster)',        N'Pneumonia (pneumokokus)',             12, N'Intramuskular'),
     ('DPT4',  N'DPT-HB-Hib 4 (booster)', N'Difteri, Pertusis, Tetanus, Hepatitis B, Hib', 18, N'Intramuskular'),
     ('MR2',   N'Campak Rubela (MR) 2',   N'Campak dan Rubela',                   18, N'Subkutan')
    ) AS t (Code, Name, Disease, AgeMonths, Route)
)
INSERT INTO dbo.Vaccines (Code, Name, Disease, AgeMonths, Route)
SELECT s.Code, s.Name, s.Disease, s.AgeMonths, s.Route
FROM src s
WHERE NOT EXISTS (SELECT 1 FROM dbo.Vaccines v WHERE v.Code = s.Code);
GO

PRINT 'ImuniKuDb is ready.';
GO
