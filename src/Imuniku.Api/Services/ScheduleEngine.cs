using Imuniku.Api.Models;

namespace Imuniku.Api.Services;

/// <summary>
/// Pure business rules for immunization schedules (no database access, easy to unit test).
/// Ported from the original Java JadwalService: target date = birth date + vaccine age in months.
/// </summary>
public static class ScheduleEngine
{
    public const string Upcoming = "MENDATANG";
    public const string Done = "SELESAI";
    public const string Postponed = "TERTUNDA";
    public const string Missed = "TERLEWAT";

    public static IReadOnlyList<ScheduleSeed> Generate(DateTime birthDate, IEnumerable<VaccineRow> vaccines)
        => vaccines
            .OrderBy(v => v.AgeMonths).ThenBy(v => v.VaccineId)
            .Select(v => new ScheduleSeed(v.VaccineId, birthDate.Date.AddMonths(v.AgeMonths)))
            .ToList();

    /// <summary>An upcoming schedule whose date has passed becomes missed.</summary>
    public static string ResolveStatus(string status, DateTime targetDate, DateTime today)
        => status == Upcoming && targetDate.Date < today.Date ? Missed : status;

    public static string? ValidateComplete(string currentStatus, DateTime completedDate,
        DateTime birthDate, DateTime today)
    {
        if (currentStatus == Done) return "This vaccine is already marked as completed.";
        if (completedDate.Date > today.Date) return "Completion date cannot be in the future.";
        if (completedDate.Date < birthDate.Date) return "Completion date cannot be before the child's birth date.";
        return null;
    }

    public static string? ValidateReschedule(string currentStatus, DateTime newDate, DateTime today)
    {
        if (currentStatus == Done) return "A completed vaccine cannot be rescheduled.";
        if (newDate.Date < today.Date) return "New date cannot be in the past.";
        return null;
    }
}
