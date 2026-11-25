using Finanzas.Api.Contracts;

namespace Finanzas.Api.Services;

public interface IFinanceService
{
    Task<IReadOnlyList<TransactionResponse>> GetTransactionsAsync(Guid userId, CancellationToken ct);
    Task<TransactionResponse> CreateTransactionAsync(Guid userId, CreateTransactionRequest request, CancellationToken ct);
    Task<TransactionResponse?> UpdateTransactionAsync(Guid userId, Guid id, CreateTransactionRequest request, CancellationToken ct);
    Task<bool> DeleteTransactionAsync(Guid userId, Guid id, CancellationToken ct);
    Task<IReadOnlyList<BudgetResponse>> GetBudgetsAsync(Guid userId, string? period, CancellationToken ct);
    Task<BudgetResponse?> CreateBudgetAsync(Guid userId, CreateBudgetRequest request, CancellationToken ct);
    Task<BudgetResponse?> UpdateBudgetAsync(Guid userId, Guid id, CreateBudgetRequest request, CancellationToken ct);
    Task<bool> DeleteBudgetAsync(Guid userId, Guid id, CancellationToken ct);
    Task<IReadOnlyList<GoalResponse>> GetGoalsAsync(Guid userId, CancellationToken ct);
    Task<GoalResponse> CreateGoalAsync(Guid userId, CreateGoalRequest request, CancellationToken ct);
    Task<GoalResponse?> UpdateGoalAsync(Guid userId, Guid id, CreateGoalRequest request, CancellationToken ct);
    Task<bool> DeleteGoalAsync(Guid userId, Guid id, CancellationToken ct);
}
