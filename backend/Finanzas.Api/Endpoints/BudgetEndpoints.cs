using System.Security.Claims;
using Finanzas.Api.Contracts;
using Finanzas.Api.Services;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.HttpResults;

namespace Finanzas.Api.Endpoints;

public static class BudgetEndpoints
{
    public static void MapBudgetEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/api/budgets")
            .WithTags("Budgets")
            .RequireAuthorization();

        group.MapGet("/", async Task<Results<Ok<IReadOnlyList<BudgetResponse>>, UnauthorizedHttpResult>> (
                string? period,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                return TypedResults.Ok(await service.GetBudgetsAsync(userId, period, ct));
            })
            .WithName("GetBudgets")
            .WithSummary("List budgets, optionally filtered by YYYY-MM period")
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapPost("/", async Task<Results<Created<BudgetResponse>, Conflict, UnauthorizedHttpResult>> (
                CreateBudgetRequest request,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                var item = await service.CreateBudgetAsync(userId, request, ct);
                return item is null
                    ? TypedResults.Conflict()
                    : TypedResults.Created($"/api/budgets/{item.Id}", item);
            })
            .WithName("CreateBudget")
            .WithSummary("Create a monthly budget")
            .Produces<BudgetResponse>(StatusCodes.Status201Created)
            .ProducesProblem(StatusCodes.Status409Conflict)
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapPut("/{id:guid}", async Task<Results<Ok<BudgetResponse>, NotFound, Conflict, UnauthorizedHttpResult>> (
                Guid id,
                CreateBudgetRequest request,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                var item = await service.UpdateBudgetAsync(userId, id, request, ct);
                if (item is not null) return TypedResults.Ok(item);
                var existingBudgets = await service.GetBudgetsAsync(userId, null, ct);
                return existingBudgets.Any(budget => budget.Id == id)
                    ? TypedResults.Conflict()
                    : TypedResults.NotFound();
            })
            .WithName("UpdateBudget")
            .WithSummary("Update a monthly budget")
            .Produces<BudgetResponse>()
            .Produces(StatusCodes.Status404NotFound)
            .ProducesProblem(StatusCodes.Status409Conflict)
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapDelete("/{id:guid}", async Task<Results<NoContent, NotFound, UnauthorizedHttpResult>> (
                Guid id,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                return await service.DeleteBudgetAsync(userId, id, ct)
                    ? TypedResults.NoContent()
                    : TypedResults.NotFound();
            })
            .WithName("DeleteBudget")
            .WithSummary("Delete a monthly budget")
            .Produces(StatusCodes.Status204NoContent)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status401Unauthorized);
    }
}
