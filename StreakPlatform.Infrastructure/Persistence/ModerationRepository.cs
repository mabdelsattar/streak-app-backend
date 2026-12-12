using Microsoft.EntityFrameworkCore;
using StreakPlatform.Application.Interfaces;
using StreakPlatform.Domain.Entities;

namespace StreakPlatform.Infrastructure.Persistence;

public class ModerationRepository : IModerationRepository
{
    private readonly AppDbContext _db;

    public ModerationRepository(AppDbContext db) => _db = db;

    public Task<bool> ReportExistsAsync(Guid reporterUserId, ReportTargetType targetType, Guid targetId, CancellationToken ct = default) =>
        _db.ContentReports.AnyAsync(r =>
            r.ReporterUserId == reporterUserId && r.TargetType == targetType && r.TargetId == targetId, ct);

    public async Task AddReportAsync(ContentReport report, CancellationToken ct = default) =>
        await _db.ContentReports.AddAsync(report, ct);

    public Task<int> CountReportersAsync(ReportTargetType targetType, Guid targetId, CancellationToken ct = default) =>
        _db.ContentReports
            .Where(r => r.TargetType == targetType && r.TargetId == targetId)
            .Select(r => r.ReporterUserId)
            .Distinct()
            .CountAsync(ct);

    public Task<UserBlock?> GetBlockAsync(Guid blockerUserId, Guid blockedUserId, CancellationToken ct = default) =>
        _db.UserBlocks.FirstOrDefaultAsync(b => b.BlockerUserId == blockerUserId && b.BlockedUserId == blockedUserId, ct);

    public async Task AddBlockAsync(UserBlock block, CancellationToken ct = default) =>
        await _db.UserBlocks.AddAsync(block, ct);

    public void RemoveBlock(UserBlock block) => _db.UserBlocks.Remove(block);

    public async Task<IReadOnlyList<(UserBlock Block, string DisplayName)>> GetBlocksAsync(Guid blockerUserId, CancellationToken ct = default)
    {
        var rows = await _db.UserBlocks
            .Where(b => b.BlockerUserId == blockerUserId)
            .OrderByDescending(b => b.CreatedAt)
            .Select(b => new { Block = b, DisplayName = b.Blocked.DisplayName ?? b.Blocked.Email })
            .ToListAsync(ct);
        return rows.Select(r => (r.Block, r.DisplayName)).ToList();
    }
}
