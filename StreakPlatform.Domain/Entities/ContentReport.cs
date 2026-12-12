namespace StreakPlatform.Domain.Entities;

public class ContentReport
{
    public Guid Id { get; set; }
    public Guid ReporterUserId { get; set; }
    public ReportTargetType TargetType { get; set; }
    public Guid TargetId { get; set; }

    /// <summary>Author of the reported content. Not a foreign key so reports survive account deletion for audit.</summary>
    public Guid? ReportedUserId { get; set; }

    public ReportReason Reason { get; set; }
    public string? Details { get; set; }
    public ReportStatus Status { get; set; } = ReportStatus.Open;
    public DateTime CreatedAt { get; set; }

    public User Reporter { get; set; } = null!;
}

public enum ReportTargetType
{
    CheckIn = 0,
    Streak = 1,
    User = 2
}

public enum ReportReason
{
    Spam = 0,
    Harassment = 1,
    HateSpeech = 2,
    Nudity = 3,
    Violence = 4,
    SelfHarm = 5,
    Other = 6
}

public enum ReportStatus
{
    Open = 0,
    ActionTaken = 1,
    Dismissed = 2
}
