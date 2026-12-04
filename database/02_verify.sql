USE ImuniKuDb;
GO
SELECT COUNT(*) AS VaccineCount FROM dbo.Vaccines;        -- expect 20
SELECT name FROM sys.tables ORDER BY name;                 -- Children, ScheduleStatusLog, Schedules, Users, Vaccines
SELECT name FROM sys.procedures WHERE name LIKE 'sp[_]%' ORDER BY name;
SELECT name FROM sys.triggers;                             -- TR_Schedules_StatusLog
SELECT * FROM dbo.vw_ChildCompleteness;                    -- empty until a child exists
GO
