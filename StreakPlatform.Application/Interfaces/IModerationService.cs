using StreakPlatform.Application.DTOs;

namespace StreakPlatform.Application.Interfaces;

public interface IModerationService
{
    Task ReportAsync(string firebaseUid, CreateReportRequest req, CancellationToken ct = default);
    Task BlockAsync(string firebaseUid, Guid blockedUserId, CancellationToken ct = default);
    Task UnblockAsync(string firebaseUid, Guid blockedUserId, CancellationToken ct = default);
    Task<IReadOnlyList<BlockedUserDto>> GetBlockedUsersAsync(string firebaseUid, CancellationToken ct = default);
}
