namespace StreakPlatform.Application.DTOs;

public record BlockedUserDto(Guid UserId, string DisplayName, DateTime BlockedAt);
