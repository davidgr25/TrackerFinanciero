using Finanzas.Api.Contracts;
using Finanzas.Api.Data;
using Finanzas.Api.Models;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace Finanzas.Api.Services;

public sealed class AuthService(
    FinanceDbContext database,
    IPasswordHashService passwordHashService,
    ITokenService tokenService) : IAuthService
{
    public async Task<AuthResponse?> RegisterAsync(
        RegisterRequest request,
        CancellationToken cancellationToken)
    {
        var normalizedEmail = NormalizeEmail(request.Email);
        if (await database.Users.AnyAsync(
                user => user.NormalizedEmail == normalizedEmail,
                cancellationToken))
        {
            return null;
        }

        var user = new FinanceUser
        {
            Id = Guid.NewGuid(),
            Email = request.Email.Trim(),
            NormalizedEmail = normalizedEmail,
            DisplayName = request.DisplayName.Trim(),
            PasswordHash = passwordHashService.Hash(request.Password),
            CreatedAt = DateTimeOffset.UtcNow,
        };
        database.Users.Add(user);
        try
        {
            await database.SaveChangesAsync(cancellationToken);
        }
        catch (DbUpdateException exception) when (
            exception.InnerException is PostgresException
            {
                SqlState: PostgresErrorCodes.UniqueViolation,
            })
        {
            return null;
        }
        return CreateResponse(user);
    }

    public async Task<AuthResponse?> LoginAsync(
        LoginRequest request,
        CancellationToken cancellationToken)
    {
        var normalizedEmail = NormalizeEmail(request.Email);
        var user = await database.Users.SingleOrDefaultAsync(
            item => item.NormalizedEmail == normalizedEmail,
            cancellationToken);
        if (user is null || !passwordHashService.Verify(request.Password, user.PasswordHash))
        {
            return null;
        }

        return CreateResponse(user);
    }

    public async Task<UserProfileResponse?> GetProfileAsync(
        Guid userId,
        CancellationToken cancellationToken)
    {
        var user = await database.Users.AsNoTracking()
            .SingleOrDefaultAsync(item => item.Id == userId, cancellationToken);
        return user is null ? null : ToProfile(user);
    }

    private AuthResponse CreateResponse(FinanceUser user)
    {
        var (token, expiresAt) = tokenService.Create(user);
        return new AuthResponse(token, expiresAt, ToProfile(user));
    }

    private static UserProfileResponse ToProfile(FinanceUser user) =>
        new(user.Id, user.Email, user.DisplayName);

    private static string NormalizeEmail(string email) => email.Trim().ToUpperInvariant();
}
