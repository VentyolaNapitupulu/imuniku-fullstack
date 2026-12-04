using Imuniku.Api.Data;
using Imuniku.Api.Models;
using Imuniku.Api.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Data.SqlClient;

namespace Imuniku.Api.Controllers;

[ApiController]
[Route("api/auth")]
public class AuthController : ControllerBase
{
    private readonly UserRepository _users;
    private readonly PasswordHasher _hasher;
    private readonly TokenService _tokens;

    public AuthController(UserRepository users, PasswordHasher hasher, TokenService tokens)
    {
        _users = users; _hasher = hasher; _tokens = tokens;
    }

    [HttpPost("register")]
    public async Task<IActionResult> Register(RegisterRequest req)
    {
        try
        {
            var id = await _users.RegisterAsync(req.FullName.Trim(), req.Email.Trim().ToLowerInvariant(),
                _hasher.Hash(req.Password));
            return StatusCode(StatusCodes.Status201Created, new { userId = id });
        }
        catch (SqlException ex) when (ex.Number == 50001)
        {
            return Conflict(new { message = "Email is already registered." });
        }
    }

    [HttpPost("login")]
    public async Task<ActionResult<AuthResponse>> Login(LoginRequest req)
    {
        var user = await _users.GetByEmailAsync(req.Email.Trim().ToLowerInvariant());
        if (user is null || !_hasher.Verify(req.Password, user.PasswordHash))
            return Unauthorized(new { message = "Invalid email or password." });

        var (token, expires) = _tokens.Create(user.UserId, user.Email);
        return new AuthResponse { Token = token, ExpiresAt = expires, FullName = user.FullName };
    }
}
