using System.Security.Claims;
using Finanzas.Api.Contracts;
using Finanzas.Api.Services;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.HttpResults;

namespace Finanzas.Api.Endpoints;

public static class GoalEndpoints
{
    public static void MapGoalEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/api/goals")
            .WithTags("Goals")
            .RequireAuthorization();

        group.MapGet("/", async Task<Results<Ok<IReadOnlyList<GoalResponse>>, UnauthorizedHttpResult>> (
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                return TypedResults.Ok(await service.GetGoalsAsync(userId, ct));
            })
            .WithName("GetGoals")
            .WithSummary("List goals owned by the authenticated user")
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapPost("/", async Task<Results<Created<GoalResponse>, UnauthorizedHttpResult>> (
                CreateGoalRequest request,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                var item = await service.CreateGoalAsync(userId, request, ct);
                return TypedResults.Created($"/api/goals/{item.Id}", item);
            })
            .WithName("CreateGoal")
            .WithSummary("Create a savings or debt goal")
            .Produces<GoalResponse>(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapPut("/{id:guid}", async Task<Results<Ok<GoalResponse>, NotFound, UnauthorizedHttpResult>> (
                Guid id,
                CreateGoalRequest request,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                var item = await service.UpdateGoalAsync(userId, id, request, ct);
                return item is null ? TypedResults.NotFound() : TypedResults.Ok(item);
            })
            .WithName("UpdateGoal")
            .WithSummary("Update a savings or debt goal")
            .Produces<GoalResponse>()
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapDelete("/{id:guid}", async Task<Results<NoContent, NotFound, UnauthorizedHttpResult>> (
                Guid id,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                return await service.DeleteGoalAsync(userId, id, ct)
                    ? TypedResults.NoContent()
                    : TypedResults.NotFound();
            })
            .WithName("DeleteGoal")
            .WithSummary("Delete a savings or debt goal")
            .Produces(StatusCodes.Status204NoContent)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status401Unauthorized);
    }
}
