using System.ComponentModel.DataAnnotations;

namespace Finanzas.Api.Contracts;

/// <summary>Payload used to create an account.</summary>
public sealed record RegisterRequest
{
    /// <summary>Account holder display name.</summary>
    [Required, StringLength(100, MinimumLength = 2)]
    public required string DisplayName { get; init; }

    /// <summary>Email address used to sign in.</summary>
    [Required, EmailAddress, StringLength(320)]
    public required string Email { get; init; }

    /// <summary>Password with at least eight characters.</summary>
    [Required, StringLength(128, MinimumLength = 8)]
    public required string Password { get; init; }
}

/// <summary>Credentials used to sign in.</summary>
public sealed record LoginRequest
{
    /// <summary>Account email address.</summary>
    [Required, EmailAddress, StringLength(320)]
    public required string Email { get; init; }

    /// <summary>Account password.</summary>
    [Required, StringLength(128, MinimumLength = 8)]
    public required string Password { get; init; }
}

/// <summary>Public profile information.</summary>
public sealed record UserProfileResponse(Guid Id, string Email, string DisplayName);

/// <summary>Authentication result with a short-lived access token.</summary>
public sealed record AuthResponse(
    string AccessToken,
    DateTimeOffset ExpiresAt,
    UserProfileResponse User);
