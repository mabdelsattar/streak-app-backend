using FirebaseAdmin.Auth;
using StreakPlatform.Application.Interfaces;

namespace StreakPlatform.Api.Auth;

public class FirebaseIdentityAdmin : IIdentityAdmin
{
    public async Task DeleteUserAsync(string firebaseUid, CancellationToken ct = default)
    {
        try
        {
            await FirebaseAuth.DefaultInstance.DeleteUserAsync(firebaseUid, ct);
        }
        catch (FirebaseAuthException ex) when (ex.AuthErrorCode == AuthErrorCode.UserNotFound)
        {
        }
    }
}
