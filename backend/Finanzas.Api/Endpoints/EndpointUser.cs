using System.Security.Claims;

namespace Finanzas.Api.Endpoints;

internal static class EndpointUser
{
    public static bool TryGetId(ClaimsPrincipal principal, out Guid userId) =>
        Guid.TryParse(principal.FindFirstValue("sub"), out userId);
}
