using System.Security.Claims;
using Finanzas.Api.Contracts;
using Finanzas.Api.Services;
using Microsoft.AspNetCore.Http;
using Microsoft.AspNetCore.Http.HttpResults;

namespace Finanzas.Api.Endpoints;

public static class TransactionEndpoints
{
    public static void MapTransactionEndpoints(this IEndpointRouteBuilder app)
    {
        var group = app.MapGroup("/api/transactions")
            .WithTags("Transactions")
            .RequireAuthorization();

        group.MapGet("/", async Task<Results<Ok<IReadOnlyList<TransactionResponse>>, UnauthorizedHttpResult>> (
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                return TypedResults.Ok(await service.GetTransactionsAsync(userId, ct));
            })
            .WithName("GetTransactions")
            .WithSummary("List transactions owned by the authenticated user")
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapPost("/", async Task<Results<Created<TransactionResponse>, UnauthorizedHttpResult>> (
                CreateTransactionRequest request,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                var item = await service.CreateTransactionAsync(userId, request, ct);
                return TypedResults.Created($"/api/transactions/{item.Id}", item);
            })
            .WithName("CreateTransaction")
            .WithSummary("Create a transaction for the authenticated user")
            .Produces<TransactionResponse>(StatusCodes.Status201Created)
            .Produces(StatusCodes.Status401Unauthorized);

        group.MapPut("/{id:guid}", async Task<Results<Ok<TransactionResponse>, NotFound, UnauthorizedHttpResult>> (
                Guid id,
                CreateTransactionRequest request,
                ClaimsPrincipal principal,
                IFinanceService service,
                CancellationToken ct) =>
            {
                if (!EndpointUser.TryGetId(principal, out var userId))
                    return TypedResults.Unauthorized();
                var item = await service.UpdateTransactionAsync(userId, id, request, ct);
                return item is null ? TypedResults.NotFound() : TypedResults.Ok(item);
            })
            .WithName("UpdateTransaction")
            .WithSummary("Update a transaction owned by the authenticated user")
            .Produces<TransactionResponse>()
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
                return await service.DeleteTransactionAsync(userId, id, ct)
                    ? TypedResults.NoContent()
                    : TypedResults.NotFound();
            })
            .WithName("DeleteTransaction")
            .WithSummary("Delete a transaction owned by the authenticated user")
            .Produces(StatusCodes.Status204NoContent)
            .Produces(StatusCodes.Status404NotFound)
            .Produces(StatusCodes.Status401Unauthorized);
    }
}
