namespace StreakPlatform.Application.Interfaces;

/// <summary>Administrative operations against the external identity provider (Firebase Auth).</summary>
public interface IIdentityAdmin
{
    /// <summary>Deletes the identity. Succeeds silently if it no longer exists.</summary>
    Task DeleteUserAsync(string firebaseUid, CancellationToken ct = default);
}
