using Finanzas.Api.Models;

namespace Finanzas.Api.Services;

public interface ITokenService
{
    (string Token, DateTimeOffset ExpiresAt) Create(FinanceUser user);
}
