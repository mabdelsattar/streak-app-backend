namespace StreakPlatform.Application.Interfaces;

public interface IAccountDataRepository
{
    /// <summary>
    /// Permanently removes the user and everything they authored in a single transaction.
    /// Streaks they created are handed to the longest-standing remaining participant, or deleted when empty.
    /// </summary>
    Task DeleteUserAndDataAsync(Guid userId, CancellationToken ct = default);
}
