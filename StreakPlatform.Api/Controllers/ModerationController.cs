using Microsoft.AspNetCore.Mvc;
using StreakPlatform.Api.Auth;
using StreakPlatform.Application.DTOs;
using StreakPlatform.Application.Interfaces;

namespace StreakPlatform.Api.Controllers;

[ApiController]
[Route("api")]
public class ModerationController : ControllerBase
{
    private readonly IModerationService _moderation;
    private readonly ICurrentUserAccessor _current;
    private readonly ILogger<ModerationController> _log;

    public ModerationController(IModerationService moderation, ICurrentUserAccessor current, ILogger<ModerationController> log)
    {
        _moderation = moderation;
        _current = current;
        _log = log;
    }

    /// <summary>Report a check-in, public streak, or user as objectionable. Idempotent per reporter and target.</summary>
    [HttpPost("reports")]
    public async Task<IActionResult> Report([FromBody] CreateReportRequest req, CancellationToken ct)
    {
        await _moderation.ReportAsync(_current.FirebaseUid, req, ct);
        _log.LogWarning("Content report filed: {TargetType} {TargetId} reason {Reason} by {FirebaseUid}",
            req.TargetType, req.TargetId, req.Reason, _current.FirebaseUid);
        return NoContent();
    }

    /// <summary>Block a user: their check-ins and public streaks disappear for the caller.</summary>
    [HttpPost("users/{userId:guid}/block")]
    public async Task<IActionResult> Block(Guid userId, CancellationToken ct)
    {
        await _moderation.BlockAsync(_current.FirebaseUid, userId, ct);
        _log.LogWarning("User {BlockedUserId} blocked by {FirebaseUid}", userId, _current.FirebaseUid);
        return NoContent();
    }

    [HttpDelete("users/{userId:guid}/block")]
    public async Task<IActionResult> Unblock(Guid userId, CancellationToken ct)
    {
        await _moderation.UnblockAsync(_current.FirebaseUid, userId, ct);
        return NoContent();
    }

    [HttpGet("users/me/blocks")]
    public async Task<IActionResult> Blocks(CancellationToken ct) =>
        Ok(await _moderation.GetBlockedUsersAsync(_current.FirebaseUid, ct));
}
