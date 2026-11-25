using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Text;
using Finanzas.Api.Models;
using Microsoft.IdentityModel.Tokens;

namespace Finanzas.Api.Services;

public sealed class TokenService(IConfiguration configuration) : ITokenService
{
    public const string Issuer = "Finanzas.Api";
    public const string Audience = "Finanzas.App";
    private static readonly TimeSpan TokenLifetime = TimeSpan.FromHours(1);

    public (string Token, DateTimeOffset ExpiresAt) Create(FinanceUser user)
    {
        var expiresAt = DateTimeOffset.UtcNow.Add(TokenLifetime);
        var key = new SymmetricSecurityKey(
            Encoding.UTF8.GetBytes(configuration["Jwt:SigningKey"]!));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);
        var token = new JwtSecurityToken(
            issuer: Issuer,
            audience: Audience,
            claims:
            [
                new Claim(JwtRegisteredClaimNames.Sub, user.Id.ToString()),
                new Claim(JwtRegisteredClaimNames.Email, user.Email),
            ],
            expires: expiresAt.UtcDateTime,
            signingCredentials: credentials);
        return (new JwtSecurityTokenHandler().WriteToken(token), expiresAt);
    }
}
