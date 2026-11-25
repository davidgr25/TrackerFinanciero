using Finanzas.Api.Contracts;
using Finanzas.Api.Services;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.HttpResults;
using System.Security.Claims;

namespace Finanzas.Api.Endpoints;

public static class AuthEndpoints
{
    public static void MapAuthEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/api/auth").WithTags("Authentication");

        group.MapPost("/register", async Task<Results<Created<AuthResponse>, Conflict>> (
                RegisterRequest request,
                IAuthService authService,
                CancellationToken cancellationToken) =>
            {
                var response = await authService.RegisterAsync(request, cancellationToken);
                return response is null
                    ? TypedResults.Conflict()
                    : TypedResults.Created("/api/auth/me", response);
            })
            .AllowAnonymous()
            .WithName("Register")
            .WithSummary("Register an account and return an access token")
            .Produces<AuthResponse>(StatusCodes.Status201Created)
            .ProducesProblem(StatusCodes.Status409Conflict);

        group.MapPost("/login", async Task<Results<Ok<AuthResponse>, UnauthorizedHttpResult>> (
                LoginRequest request,
                IAuthService authService,
                CancellationToken cancellationToken) =>
            {
                var response = await authService.LoginAsync(request, cancellationToken);
                return response is null
                    ? TypedResults.Unauthorized()
                    : TypedResults.Ok(response);
            })
            .AllowAnonymous()
            .WithName("Login")
            .WithSummary("Authenticate and return a short-lived access token")
            .Produces<AuthResponse>()
            .ProducesProblem(StatusCodes.Status401Unauthorized);

        group.MapGet("/me", async Task<Results<Ok<UserProfileResponse>, NotFound>> (
                ClaimsPrincipal principal,
                IAuthService authService,
                CancellationToken cancellationToken) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.NotFound();
                var profile = await authService.GetProfileAsync(userId, cancellationToken);
                return profile is null ? TypedResults.NotFound() : TypedResults.Ok(profile);
            })
            .RequireAuthorization()
            .WithName("GetCurrentProfile")
            .WithSummary("Get the authenticated user's profile")
            .Produces<UserProfileResponse>()
            .Produces(StatusCodes.Status401Unauthorized);
    }
}
