using Imuniku.Api.Models;
using Imuniku.Api.Services;
using Xunit;

namespace Imuniku.Api.Tests;

public class ScheduleEngineTests
{
    private static readonly VaccineRow[] Vaccines =
    {
        new() { VaccineId = 1, Code = "HB0", Name = "Hepatitis B-0", AgeMonths = 0 },
        new() { VaccineId = 2, Code = "BCG", Name = "BCG", AgeMonths = 1 },
        new() { VaccineId = 3, Code = "MR2", Name = "MR 2", AgeMonths = 18 },
    };

    [Fact]
    public void Generate_AddsVaccineAgeInMonthsToBirthDate()
    {
        var seeds = ScheduleEngine.Generate(new DateTime(2026, 1, 31), Vaccines);

        Assert.Equal(3, seeds.Count);
        Assert.Equal(new DateTime(2026, 1, 31), seeds[0].TargetDate);
        Assert.Equal(new DateTime(2026, 2, 28), seeds[1].TargetDate); // month-end clamp
        Assert.Equal(new DateTime(2027, 7, 31), seeds[2].TargetDate);
    }

    [Theory]
    [InlineData("MENDATANG", "2026-01-01", "2026-02-01", "TERLEWAT")]
    [InlineData("MENDATANG", "2026-02-01", "2026-02-01", "MENDATANG")]
    [InlineData("SELESAI", "2026-01-01", "2026-02-01", "SELESAI")]
    [InlineData("TERTUNDA", "2026-01-01", "2026-02-01", "TERTUNDA")]
    public void ResolveStatus_OnlyUpcomingBecomesMissed(string status, string target, string today, string expected)
        => Assert.Equal(expected,
            ScheduleEngine.ResolveStatus(status, DateTime.Parse(target), DateTime.Parse(today)));

    [Fact]
    public void ValidateComplete_RejectsFutureAndPreBirthDates()
    {
        var birth = new DateTime(2026, 1, 1);
        var today = new DateTime(2026, 6, 1);

        Assert.NotNull(ScheduleEngine.ValidateComplete("MENDATANG", today.AddDays(1), birth, today));
        Assert.NotNull(ScheduleEngine.ValidateComplete("MENDATANG", birth.AddDays(-1), birth, today));
        Assert.NotNull(ScheduleEngine.ValidateComplete("SELESAI", today, birth, today));
        Assert.Null(ScheduleEngine.ValidateComplete("TERLEWAT", today, birth, today));
    }

    [Fact]
    public void ValidateReschedule_RejectsCompletedAndPastDates()
    {
        var today = new DateTime(2026, 6, 1);

        Assert.NotNull(ScheduleEngine.ValidateReschedule("SELESAI", today.AddDays(5), today));
        Assert.NotNull(ScheduleEngine.ValidateReschedule("MENDATANG", today.AddDays(-1), today));
        Assert.Null(ScheduleEngine.ValidateReschedule("TERLEWAT", today.AddDays(3), today));
    }
}
