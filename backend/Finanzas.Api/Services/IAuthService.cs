using Finanzas.Api.Contracts;

namespace Finanzas.Api.Services;

public interface IAuthService
{
    Task<AuthResponse?> RegisterAsync(RegisterRequest request, CancellationToken cancellationToken);
    Task<AuthResponse?> LoginAsync(LoginRequest request, CancellationToken cancellationToken);
    Task<UserProfileResponse?> GetProfileAsync(Guid userId, CancellationToken cancellationToken);
}
