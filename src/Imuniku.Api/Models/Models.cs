using System.ComponentModel.DataAnnotations;

namespace Imuniku.Api.Models;

// ---------- Requests ----------
public class RegisterRequest
{
    [Required, StringLength(100)] public string FullName { get; set; } = "";
    [Required, EmailAddress, StringLength(150)] public string Email { get; set; } = "";
    [Required, MinLength(8), StringLength(100)] public string Password { get; set; } = "";
}

public class LoginRequest
{
    [Required, EmailAddress] public string Email { get; set; } = "";
    [Required] public string Password { get; set; } = "";
}

public class CreateChildRequest
{
    [Required, StringLength(100)] public string FullName { get; set; } = "";
    [Required] public DateTime BirthDate { get; set; }
    [Required, RegularExpression("^[LP]$", ErrorMessage = "Gender must be 'L' or 'P'.")] public string Gender { get; set; } = "";
}

public class CompleteScheduleRequest
{
    /// <summary>Date the vaccine was given. Defaults to today when omitted.</summary>
    public DateTime? CompletedDate { get; set; }
}

public class RescheduleRequest
{
    [Required] public DateTime NewDate { get; set; }
}

// ---------- Responses / DB rows ----------
public class AuthResponse
{
    public string Token { get; set; } = "";
    public DateTime ExpiresAt { get; set; }
    public string FullName { get; set; } = "";
}

public class UserRow
{
    public int UserId { get; set; }
    public string FullName { get; set; } = "";
    public string Email { get; set; } = "";
    public string PasswordHash { get; set; } = "";
}

public class ChildResponse
{
    public int ChildId { get; set; }
    public string FullName { get; set; } = "";
    public DateTime BirthDate { get; set; }
    public string Gender { get; set; } = "";
}

public class VaccineRow
{
    public int VaccineId { get; set; }
    public string Code { get; set; } = "";
    public string Name { get; set; } = "";
    public string Disease { get; set; } = "";
    public int AgeMonths { get; set; }
    public string Route { get; set; } = "";
}

public class ScheduleResponse
{
    public int ScheduleId { get; set; }
    public int ChildId { get; set; }
    public int VaccineId { get; set; }
    public string VaccineName { get; set; } = "";
    public string Disease { get; set; } = "";
    public DateTime TargetDate { get; set; }
    public string Status { get; set; } = "";
    public DateTime? CompletedDate { get; set; }
}

public class CompletenessResponse
{
    public int ChildId { get; set; }
    public int TotalVaccines { get; set; }
    public int Completed { get; set; }
    public int Missed { get; set; }
    public int Postponed { get; set; }
    public int Upcoming { get; set; }
    public decimal CompletionPercent { get; set; }
}

public class ReminderRow
{
    public int ScheduleId { get; set; }
    public string Email { get; set; } = "";
    public string ParentName { get; set; } = "";
    public string ChildName { get; set; } = "";
    public string VaccineName { get; set; } = "";
    public DateTime TargetDate { get; set; }
}

public record ScheduleSeed(int VaccineId, DateTime TargetDate);
