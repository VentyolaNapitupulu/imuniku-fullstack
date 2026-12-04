using System.Data;
using Dapper;
using Imuniku.Api.Models;
using Microsoft.Data.SqlClient;

namespace Imuniku.Api.Data;

public interface IDbConnectionFactory
{
    SqlConnection Create();
}

public class SqlConnectionFactory : IDbConnectionFactory
{
    private readonly string _connectionString;

    public SqlConnectionFactory(IConfiguration config)
    {
        _connectionString = config.GetConnectionString("Default")
            ?? throw new InvalidOperationException("ConnectionStrings:Default is missing.");
    }

    public SqlConnection Create() => new(_connectionString);
}

public class UserRepository
{
    private readonly IDbConnectionFactory _db;
    public UserRepository(IDbConnectionFactory db) => _db = db;

    /// <summary>Throws SqlException (Number 50001) when the email already exists.</summary>
    public async Task<int> RegisterAsync(string fullName, string email, string passwordHash)
    {
        await using var conn = _db.Create();
        return await conn.ExecuteScalarAsync<int>("dbo.sp_RegisterUser",
            new { FullName = fullName, Email = email, PasswordHash = passwordHash },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<UserRow?> GetByEmailAsync(string email)
    {
        await using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<UserRow>("dbo.sp_GetUserByEmail",
            new { Email = email }, commandType: CommandType.StoredProcedure);
    }
}

public class ChildRepository
{
    private readonly IDbConnectionFactory _db;
    public ChildRepository(IDbConnectionFactory db) => _db = db;

    public async Task<IReadOnlyList<VaccineRow>> GetVaccinesAsync()
    {
        await using var conn = _db.Create();
        var rows = await conn.QueryAsync<VaccineRow>("dbo.sp_GetVaccines",
            commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<IReadOnlyList<ChildResponse>> GetByUserAsync(int userId)
    {
        await using var conn = _db.Create();
        var rows = await conn.QueryAsync<ChildResponse>("dbo.sp_GetChildren",
            new { UserId = userId }, commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    /// <summary>Returns null when the child does not exist OR belongs to another user.</summary>
    public async Task<ChildResponse?> GetOwnedAsync(int childId, int userId)
    {
        await using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<ChildResponse>("dbo.sp_GetChild",
            new { ChildId = childId, UserId = userId }, commandType: CommandType.StoredProcedure);
    }

    /// <summary>Creates the child and all generated schedules in one transaction.</summary>
    public async Task<int> CreateWithSchedulesAsync(
        int userId, CreateChildRequest req, IEnumerable<ScheduleSeed> seeds)
    {
        await using var conn = _db.Create();
        await conn.OpenAsync();
        await using var tx = await conn.BeginTransactionAsync();
        try
        {
            var childId = await conn.ExecuteScalarAsync<int>("dbo.sp_CreateChild",
                new { UserId = userId, FullName = req.FullName, BirthDate = req.BirthDate.Date, Gender = req.Gender },
                tx, commandType: CommandType.StoredProcedure);

            foreach (var s in seeds)
            {
                await conn.ExecuteAsync("dbo.sp_InsertSchedule",
                    new { ChildId = childId, s.VaccineId, TargetDate = s.TargetDate.Date },
                    tx, commandType: CommandType.StoredProcedure);
            }

            await tx.CommitAsync();
            return childId;
        }
        catch
        {
            await tx.RollbackAsync();
            throw;
        }
    }
}

public class ScheduleRepository
{
    private readonly IDbConnectionFactory _db;
    public ScheduleRepository(IDbConnectionFactory db) => _db = db;

    public async Task MarkOverdueAsync(int? childId)
    {
        await using var conn = _db.Create();
        await conn.ExecuteAsync("dbo.sp_MarkOverdue", new { ChildId = childId },
            commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<ScheduleResponse>> GetByChildAsync(int childId, int userId)
    {
        await using var conn = _db.Create();
        var rows = await conn.QueryAsync<ScheduleResponse>("dbo.sp_GetSchedules",
            new { ChildId = childId, UserId = userId }, commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task<ScheduleResponse?> GetOwnedAsync(int scheduleId, int userId)
    {
        await using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<ScheduleResponse>("dbo.sp_GetSchedule",
            new { ScheduleId = scheduleId, UserId = userId }, commandType: CommandType.StoredProcedure);
    }

    public async Task<bool> UpdateStatusAsync(int scheduleId, int userId, string status,
        DateTime? completedDate, DateTime? newTargetDate)
    {
        await using var conn = _db.Create();
        var affected = await conn.ExecuteScalarAsync<int>("dbo.sp_UpdateScheduleStatus",
            new
            {
                ScheduleId = scheduleId,
                UserId = userId,
                Status = status,
                CompletedDate = completedDate?.Date,
                NewTargetDate = newTargetDate?.Date
            }, commandType: CommandType.StoredProcedure);
        return affected > 0;
    }

    public async Task<CompletenessResponse?> GetCompletenessAsync(int childId, int userId)
    {
        await using var conn = _db.Create();
        return await conn.QuerySingleOrDefaultAsync<CompletenessResponse>("dbo.sp_GetCompleteness",
            new { ChildId = childId, UserId = userId }, commandType: CommandType.StoredProcedure);
    }

    public async Task<IReadOnlyList<ReminderRow>> GetDueRemindersAsync(int daysAhead)
    {
        await using var conn = _db.Create();
        var rows = await conn.QueryAsync<ReminderRow>("dbo.sp_GetDueReminders",
            new { DaysAhead = daysAhead }, commandType: CommandType.StoredProcedure);
        return rows.ToList();
    }

    public async Task MarkReminderSentAsync(int scheduleId)
    {
        await using var conn = _db.Create();
        await conn.ExecuteAsync("dbo.sp_MarkReminderSent", new { ScheduleId = scheduleId },
            commandType: CommandType.StoredProcedure);
    }
}
