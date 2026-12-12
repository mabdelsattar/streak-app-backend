using Microsoft.EntityFrameworkCore;
using StreakPlatform.Application.Interfaces;

namespace StreakPlatform.Infrastructure.Persistence;

public class AccountDataRepository : IAccountDataRepository
{
    private readonly AppDbContext _db;

    public AccountDataRepository(AppDbContext db) => _db = db;

    public async Task DeleteUserAndDataAsync(Guid userId, CancellationToken ct = default)
    {
        await using var tx = await _db.Database.BeginTransactionAsync(ct);

        var ownedStreakIds = await _db.Streaks
            .Where(s => s.CreatedBy == userId)
            .Select(s => s.Id)
            .ToListAsync(ct);

        foreach (var streakId in ownedStreakIds)
        {
            var heir = await _db.Participants
                .Where(p => p.StreakId == streakId && p.UserId != userId && p.IsActive)
                .OrderBy(p => p.JoinedAt)
                .Select(p => (Guid?)p.UserId)
                .FirstOrDefaultAsync(ct);

            if (heir is Guid heirId)
                await _db.Streaks.Where(s => s.Id == streakId)
                    .ExecuteUpdateAsync(s => s.SetProperty(x => x.CreatedBy, heirId), ct);
            else
                await _db.Streaks.Where(s => s.Id == streakId).ExecuteDeleteAsync(ct);
        }

        // These relationships are Restrict/NoAction, so they must go before the user row.
        await _db.CheckInReactions.Where(r => r.ReactorUserId == userId).ExecuteDeleteAsync(ct);
        await _db.CheckIns.Where(c => c.UserId == userId).ExecuteDeleteAsync(ct);
        await _db.StreakProtections.Where(p => p.UserId == userId).ExecuteDeleteAsync(ct);
        await _db.UserBlocks.Where(b => b.BlockerUserId == userId || b.BlockedUserId == userId).ExecuteDeleteAsync(ct);

        // Participants, points transactions, purchases and filed reports cascade from here.
        await _db.Users.Where(u => u.Id == userId).ExecuteDeleteAsync(ct);

        await tx.CommitAsync(ct);
    }
}
