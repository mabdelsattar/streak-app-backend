using StreakPlatform.Application.DTOs;

namespace StreakPlatform.Application.Interfaces;

public interface ICheckInService
{
    /// <param name="allowZeroBalance">
    /// True for the store-distributed mobile apps, which can't sell points and so must not lock users out at a zero balance.
    /// </param>
    Task<CheckInResultDto> RecordAsync(string firebaseUid, Guid streakId, CheckInRequest req, bool allowZeroBalance = false, CancellationToken ct = default);
    Task<TodayStatusDto> GetTodayStatusAsync(string firebaseUid, Guid streakId, CancellationToken ct = default);
    Task<StreakStatusDto> GetStreakStatusAsync(string firebaseUid, Guid streakId, CancellationToken ct = default);
    Task<IReadOnlyList<CheckInFeedItemDto>> GetFeedAsync(string firebaseUid, Guid streakId, int take, int skip, CancellationToken ct = default);
}
