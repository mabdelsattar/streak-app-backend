using StreakPlatform.Domain.Entities;

namespace StreakPlatform.Application.Interfaces;

public interface IModerationRepository
{
    Task<bool> ReportExistsAsync(Guid reporterUserId, ReportTargetType targetType, Guid targetId, CancellationToken ct = default);
    Task AddReportAsync(ContentReport report, CancellationToken ct = default);

    /// <summary>Number of distinct users who reported the target, excluding any report not yet saved.</summary>
    Task<int> CountReportersAsync(ReportTargetType targetType, Guid targetId, CancellationToken ct = default);

    Task<UserBlock?> GetBlockAsync(Guid blockerUserId, Guid blockedUserId, CancellationToken ct = default);
    Task AddBlockAsync(UserBlock block, CancellationToken ct = default);
    void RemoveBlock(UserBlock block);
    Task<IReadOnlyList<(UserBlock Block, string DisplayName)>> GetBlocksAsync(Guid blockerUserId, CancellationToken ct = default);
}
