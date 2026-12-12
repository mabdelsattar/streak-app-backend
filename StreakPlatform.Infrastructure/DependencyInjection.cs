using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Configuration;
using Microsoft.Extensions.DependencyInjection;
using StreakPlatform.Application.Common;
using StreakPlatform.Application.Interfaces;
using StreakPlatform.Application.Services;
using StreakPlatform.Infrastructure.Persistence;
using StreakPlatform.Infrastructure.Services;
using StreakPlatform.Infrastructure.Storage;

namespace StreakPlatform.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(this IServiceCollection services, IConfiguration config)
    {
        var cs = config.GetConnectionString("Default")
            ?? throw new InvalidOperationException("Missing ConnectionStrings:Default (SQL Server).");

        var enableSensitive = config.GetValue("Database:EnableSensitiveDataLogging", false);
        var enableDetailedErrors = config.GetValue("Database:EnableDetailedErrors", false);

        services.AddDbContext<AppDbContext>(o =>
        {
            o.UseSqlServer(cs);
            if (enableSensitive) o.EnableSensitiveDataLogging();
            if (enableDetailedErrors) o.EnableDetailedErrors();
        });

        services.Configure<AppOptions>(config.GetSection("App"));

        // Repositories
        services.AddScoped<IUserRepository, UserRepository>();
        services.AddScoped<IStreakRepository, StreakRepository>();
        services.AddScoped<IParticipantRepository, ParticipantRepository>();
        services.AddScoped<ICheckInRepository, CheckInRepository>();
        services.AddScoped<IProtectionRepository, ProtectionRepository>();
        services.AddScoped<IPointsTransactionRepository, PointsTransactionRepository>();
        services.AddScoped<IReactionRepository, ReactionRepository>();
        services.AddScoped<IPointsPurchaseRepository, PointsPurchaseRepository>();
        services.AddScoped<IModerationRepository, ModerationRepository>();
        services.AddScoped<IAccountDataRepository, AccountDataRepository>();
        services.AddScoped<IUnitOfWork, UnitOfWork>();

        // Helpers
        services.AddScoped<InviteCodeGenerator>();
        services.AddScoped<InviteUrlBuilder>();

        // Storage provider switch
        var provider = config["App:MediaStorage:Provider"]
                       ?? config["MediaStorage:Provider"]
                       ?? "Local";
        if (provider.Equals("Gcs", StringComparison.OrdinalIgnoreCase))
            services.AddSingleton<IMediaStorage, GcsMediaStorage>();
        else
            services.AddSingleton<IMediaStorage, LocalMediaStorage>();

        // Services
        services.AddScoped<IUserService, UserService>();
        services.AddScoped<IStreakService, StreakService>();
        services.AddScoped<ICheckInService, CheckInService>();
        services.AddScoped<IPointsService, PointsService>();
        services.AddScoped<IMissedDayRecoveryService, MissedDayRecoveryService>();
        services.AddScoped<IReactionService, ReactionService>();
        services.AddScoped<IModerationService, ModerationService>();

        // Payments (mock by default; swap IPaymentProvider for Stripe etc. later)
        services.AddSingleton<IPaymentProvider, MockPaymentProvider>();
        services.AddScoped<IPaymentService, PaymentService>();

        // Text moderation — Gemini or Mock based on config
        var textProvider = config["App:TextValidation:Provider"] ?? "Mock";
        if (textProvider.Equals("Gemini", StringComparison.OrdinalIgnoreCase))
        {
            services.AddHttpClient<GeminiTextModerationService>();
            services.AddScoped<ITextModerationService, GeminiTextModerationService>();
        }
        else
        {
            services.AddScoped<ITextModerationService, MockTextModerationService>();
        }

        return services;
    }
}
