using Imuniku.Api.Data;
using Imuniku.Api.Models;
using Imuniku.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Imuniku.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/schedules")]
public class SchedulesController : ControllerBase
{
    private readonly ChildRepository _children;
    private readonly ScheduleRepository _schedules;

    public SchedulesController(ChildRepository children, ScheduleRepository schedules)
    {
        _children = children; _schedules = schedules;
    }

    private int UserId => int.Parse(User.FindFirst("sub")!.Value);

    [HttpPut("{id:int}/complete")]
    public async Task<ActionResult<ScheduleResponse>> Complete(int id, CompleteScheduleRequest req)
    {
        var schedule = await _schedules.GetOwnedAsync(id, UserId);
        if (schedule is null) return NotFound();
        var child = await _children.GetOwnedAsync(schedule.ChildId, UserId);
        if (child is null) return NotFound();

        var date = (req.CompletedDate ?? DateTime.Today).Date;
        var error = ScheduleEngine.ValidateComplete(schedule.Status, date, child.BirthDate, DateTime.Today);
        if (error is not null) return BadRequest(new { message = error });

        await _schedules.UpdateStatusAsync(id, UserId, ScheduleEngine.Done, date, null);
        return Ok(await _schedules.GetOwnedAsync(id, UserId));
    }

    [HttpPut("{id:int}/reschedule")]
    public async Task<ActionResult<ScheduleResponse>> Reschedule(int id, RescheduleRequest req)
    {
        var schedule = await _schedules.GetOwnedAsync(id, UserId);
        if (schedule is null) return NotFound();

        var error = ScheduleEngine.ValidateReschedule(schedule.Status, req.NewDate, DateTime.Today);
        if (error is not null) return BadRequest(new { message = error });

        await _schedules.UpdateStatusAsync(id, UserId, ScheduleEngine.Postponed, null, req.NewDate);
        return Ok(await _schedules.GetOwnedAsync(id, UserId));
    }
}
