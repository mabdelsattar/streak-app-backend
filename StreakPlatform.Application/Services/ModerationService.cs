using Microsoft.Extensions.Options;
using StreakPlatform.Application.Common;
using StreakPlatform.Application.DTOs;
using StreakPlatform.Application.Interfaces;
using StreakPlatform.Domain.Entities;

namespace StreakPlatform.Application.Services;

public class ModerationService : IModerationService
{
    private readonly IUserRepository _users;
    private readonly IStreakRepository _streaks;
    private readonly IParticipantRepository _participants;
    private readonly ICheckInRepository _checkIns;
    private readonly IModerationRepository _moderation;
    private readonly IUnitOfWork _uow;
    private readonly AppOptions _options;

    public ModerationService(
        IUserRepository users,
        IStreakRepository streaks,
        IParticipantRepository participants,
        ICheckInRepository checkIns,
        IModerationRepository moderation,
        IUnitOfWork uow,
        IOptions<AppOptions> options)
    {
        _users = users;
        _streaks = streaks;
        _participants = participants;
        _checkIns = checkIns;
        _moderation = moderation;
        _uow = uow;
        _options = options.Value;
    }

    public async Task ReportAsync(string firebaseUid, CreateReportRequest req, CancellationToken ct = default)
    {
        var user = await GetUserOrThrow(firebaseUid, ct);

        CheckIn? checkIn = null;
        Streak? streak = null;
        Guid reportedUserId;

        switch (req.TargetType)
        {
            case ReportTargetType.CheckIn:
                checkIn = await _checkIns.GetByIdAsync(req.TargetId, ct)
                    ?? throw new NotFoundException("Check-in not found.");
                if (!await _participants.IsActiveAsync(user.Id, checkIn.StreakId, ct))
                    throw new ForbiddenException("You are not a participant of this streak.");
                reportedUserId = checkIn.UserId;
                break;

            case ReportTargetType.Streak:
                streak = await _streaks.GetByIdAsync(req.TargetId, ct)
                    ?? throw new NotFoundException("Streak not found.");
                if (!streak.IsPublic && !await _participants.IsActiveAsync(user.Id, streak.Id, ct))
                    throw new ForbiddenException("You are not a participant of this streak.");
                reportedUserId = streak.CreatedBy;
                break;

            case ReportTargetType.User:
                var target = await _users.GetByIdAsync(req.TargetId, ct)
                    ?? throw new NotFoundException("User not found.");
                reportedUserId = target.Id;
                break;

            default:
                throw new ValidationException("Unsupported report target.");
        }

        if (reportedUserId == user.Id)
            throw new ValidationException("You can't report your own content.");

        if (await _moderation.ReportExistsAsync(user.Id, req.TargetType, req.TargetId, ct))
            return;

        await _moderation.AddReportAsync(new ContentReport
        {
            Id = Guid.NewGuid(),
            ReporterUserId = user.Id,
            TargetType = req.TargetType,
            TargetId = req.TargetId,
            ReportedUserId = reportedUserId,
            Reason = req.Reason,
            Details = string.IsNullOrWhiteSpace(req.Details) ? null : req.Details.Trim(),
            Status = ReportStatus.Open,
            CreatedAt = DateTime.UtcNow
        }, ct);

        var threshold = _options.Moderation.AutoHideReportThreshold;
        if (threshold > 0)
        {
            var reporters = await _moderation.CountReportersAsync(req.TargetType, req.TargetId, ct) + 1;
            if (reporters >= threshold)
            {
                if (checkIn is not null) checkIn.IsHidden = true;
                if (streak is not null) streak.IsHidden = true;
            }
        }

        await _uow.SaveChangesAsync(ct);
    }

    public async Task BlockAsync(string firebaseUid, Guid blockedUserId, CancellationToken ct = default)
    {
        var user = await GetUserOrThrow(firebaseUid, ct);
        if (blockedUserId == user.Id)
            throw new ValidationException("You can't block yourself.");

        _ = await _users.GetByIdAsync(blockedUserId, ct)
            ?? throw new NotFoundException("User not found.");

        if (await _moderation.GetBlockAsync(user.Id, blockedUserId, ct) is not null)
            return;

        await _moderation.AddBlockAsync(new UserBlock
        {
            Id = Guid.NewGuid(),
            BlockerUserId = user.Id,
            BlockedUserId = blockedUserId,
            CreatedAt = DateTime.UtcNow
        }, ct);
        await _uow.SaveChangesAsync(ct);
    }

    public async Task UnblockAsync(string firebaseUid, Guid blockedUserId, CancellationToken ct = default)
    {
        var user = await GetUserOrThrow(firebaseUid, ct);
        var block = await _moderation.GetBlockAsync(user.Id, blockedUserId, ct);
        if (block is null) return;

        _moderation.RemoveBlock(block);
        await _uow.SaveChangesAsync(ct);
    }

    public async Task<IReadOnlyList<BlockedUserDto>> GetBlockedUsersAsync(string firebaseUid, CancellationToken ct = default)
    {
        var user = await GetUserOrThrow(firebaseUid, ct);
        var rows = await _moderation.GetBlocksAsync(user.Id, ct);
        return rows.Select(r => new BlockedUserDto(r.Block.BlockedUserId, r.DisplayName, r.Block.CreatedAt)).ToList();
    }

    private async Task<User> GetUserOrThrow(string firebaseUid, CancellationToken ct) =>
        await _users.GetByFirebaseUidAsync(firebaseUid, ct)
            ?? throw new NotFoundException("User not initialized.");
}
