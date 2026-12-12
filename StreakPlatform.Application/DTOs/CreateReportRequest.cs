using System.ComponentModel.DataAnnotations;
using StreakPlatform.Domain.Entities;

namespace StreakPlatform.Application.DTOs;

public class CreateReportRequest
{
    [Required]
    public ReportTargetType TargetType { get; set; }

    [Required]
    public Guid TargetId { get; set; }

    [Required]
    public ReportReason Reason { get; set; }

    [MaxLength(500)]
    public string? Details { get; set; }
}
