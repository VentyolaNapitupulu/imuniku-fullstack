using Imuniku.Api.Data;
using Imuniku.Api.Models;
using Imuniku.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Imuniku.Api.Controllers;

[ApiController]
[Authorize]
[Route("api/children")]
public class ChildrenController : ControllerBase
{
    private readonly ChildRepository _children;
    private readonly ScheduleRepository _schedules;

    public ChildrenController(ChildRepository children, ScheduleRepository schedules)
    {
        _children = children; _schedules = schedules;
    }

    private int UserId => int.Parse(User.FindFirst("sub")!.Value);

    [HttpGet]
    public async Task<IReadOnlyList<ChildResponse>> List() => await _children.GetByUserAsync(UserId);

    [HttpPost]
    public async Task<ActionResult<ChildResponse>> Create(CreateChildRequest req)
    {
        if (req.BirthDate.Date > DateTime.Today)
            return BadRequest(new { message = "Birth date cannot be in the future." });

        var vaccines = await _children.GetVaccinesAsync();
        var seeds = ScheduleEngine.Generate(req.BirthDate, vaccines);
        var id = await _children.CreateWithSchedulesAsync(UserId, req, seeds);

        var child = await _children.GetOwnedAsync(id, UserId);
        return CreatedAtAction(nameof(Schedules), new { id }, child);
    }

    [HttpGet("{id:int}/schedules")]
    public async Task<ActionResult<IReadOnlyList<ScheduleResponse>>> Schedules(int id)
    {
        if (await _children.GetOwnedAsync(id, UserId) is null) return NotFound();
        await _schedules.MarkOverdueAsync(id);
        return Ok(await _schedules.GetByChildAsync(id, UserId));
    }

    [HttpGet("{id:int}/completeness")]
    public async Task<ActionResult<CompletenessResponse>> Completeness(int id)
    {
        if (await _children.GetOwnedAsync(id, UserId) is null) return NotFound();
        await _schedules.MarkOverdueAsync(id);
        var report = await _schedules.GetCompletenessAsync(id, UserId);
        if (report is null) return NotFound();
        return Ok(report);
    }
}
