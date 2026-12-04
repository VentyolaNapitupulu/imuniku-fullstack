using Imuniku.Api.Data;

namespace Imuniku.Api.Services;

/// <summary>
/// Background job: marks overdue schedules and sends (logs) reminders for vaccines due soon.
/// Replace the log line with an email/push sender when needed.
/// </summary>
public class ReminderService : BackgroundService
{
    private readonly ScheduleRepository _schedules;
    private readonly ILogger<ReminderService> _log;
    private readonly TimeSpan _interval;
    private readonly int _daysAhead;

    public ReminderService(ScheduleRepository schedules, IConfiguration config, ILogger<ReminderService> log)
    {
        _schedules = schedules;
        _log = log;
        _interval = TimeSpan.FromMinutes(config.GetValue("Reminder:IntervalMinutes", 60));
        _daysAhead = config.GetValue("Reminder:DaysAhead", 7);
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        await Task.Delay(TimeSpan.FromSeconds(10), stoppingToken);
        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await _schedules.MarkOverdueAsync(null);
                var due = await _schedules.GetDueRemindersAsync(_daysAhead);
                foreach (var r in due)
                {
                    _log.LogInformation("Reminder to {Email}: {Child} is due for {Vaccine} on {Date:yyyy-MM-dd}",
                        r.Email, r.ChildName, r.VaccineName, r.TargetDate);
                    await _schedules.MarkReminderSentAsync(r.ScheduleId);
                }
            }
            catch (Exception ex) when (ex is not OperationCanceledException)
            {
                _log.LogError(ex, "Reminder job failed; will retry on the next cycle.");
            }

            await Task.Delay(_interval, stoppingToken);
        }
    }
}
