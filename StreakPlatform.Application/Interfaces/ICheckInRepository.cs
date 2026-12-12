using StreakPlatform.Domain.Entities;

namespace StreakPlatform.Application.Interfaces;

public interface ICheckInRepository
{
    Task<bool> ExistsAsync(Guid userId, Guid streakId, DateOnly date, CancellationToken ct = default);
    Task<CheckIn?> GetByIdAsync(Guid id, CancellationToken ct = default);
    Task AddAsync(CheckIn checkIn, CancellationToken ct = default);
    Task<IReadOnlyList<DateOnly>> GetUserDatesAsync(Guid userId, Guid streakId, CancellationToken ct = default);
    Task<IReadOnlyDictionary<Guid, IReadOnlyList<DateOnly>>> GetDatesByUsersAsync(
        IEnumerable<Guid> userIds, Guid streakId, CancellationToken ct = default);
    Task<IReadOnlyList<Guid>> GetUsersCheckedInOnDateAsync(Guid streakId, DateOnly date, CancellationToken ct = default);

    /// <summary>
    /// Returns recent check-ins (with note or media) for a streak, paired with the author's display name.
    /// Excludes hidden check-ins (except the viewer's own), authors the viewer blocked, and check-ins the viewer reported.
    /// </summary>
    Task<IReadOnlyList<(CheckIn CheckIn, string DisplayName)>> GetFeedAsync(
        Guid streakId, Guid viewerUserId, int take, int skip, CancellationToken ct = default);
}
