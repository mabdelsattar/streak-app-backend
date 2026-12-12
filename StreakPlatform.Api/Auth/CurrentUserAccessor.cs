using Microsoft.AspNetCore.Http;

namespace StreakPlatform.Api.Auth;

public interface ICurrentUserAccessor
{
    string FirebaseUid { get; }
    string? Email { get; }
    string? Name { get; }

    /// <summary>True when the request comes from the Android or iOS store app (sent via the X-Client-Platform header).</summary>
    bool IsNativeApp { get; }
}

public class CurrentUserAccessor : ICurrentUserAccessor
{
    public const string ClientPlatformHeader = "X-Client-Platform";

    private readonly IHttpContextAccessor _ctx;

    public CurrentUserAccessor(IHttpContextAccessor ctx) => _ctx = ctx;

    public string FirebaseUid =>
        _ctx.HttpContext?.Items[FirebaseAuthMiddleware.FirebaseUidItemKey] as string
            ?? throw new InvalidOperationException("No authenticated Firebase user on request.");

    public string? Email =>
        _ctx.HttpContext?.Items[FirebaseAuthMiddleware.FirebaseEmailItemKey] as string;

    public string? Name =>
        _ctx.HttpContext?.Items[FirebaseAuthMiddleware.FirebaseNameItemKey] as string;

    public bool IsNativeApp =>
        _ctx.HttpContext?.Request.Headers[ClientPlatformHeader].ToString().ToLowerInvariant() is "android" or "ios";
}
