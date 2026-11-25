using Finanzas.Api.Contracts;
using Finanzas.Api.Data;
using Finanzas.Api.Models;
using Microsoft.EntityFrameworkCore;
using Npgsql;

namespace Finanzas.Api.Services;

public sealed class FinanceService(FinanceDbContext database) : IFinanceService
{
    public async Task<IReadOnlyList<TransactionResponse>> GetTransactionsAsync(
        Guid userId,
        CancellationToken ct) =>
        await database.Transactions.AsNoTracking()
            .Where(item => item.UserId == userId)
            .OrderByDescending(item => item.Date)
            .Select(item => ToResponse(item))
            .ToListAsync(ct);

    public async Task<TransactionResponse> CreateTransactionAsync(
        Guid userId,
        CreateTransactionRequest request,
        CancellationToken ct)
    {
        var item = new FinanceTransaction { Id = Guid.NewGuid(), UserId = userId };
        Apply(item, request);
        database.Transactions.Add(item);
        await database.SaveChangesAsync(ct);
        return ToResponse(item);
    }

    public async Task<TransactionResponse?> UpdateTransactionAsync(
        Guid userId,
        Guid id,
        CreateTransactionRequest request,
        CancellationToken ct)
    {
        var item = await database.Transactions
            .SingleOrDefaultAsync(value => value.Id == id && value.UserId == userId, ct);
        if (item is null) return null;
        Apply(item, request);
        await database.SaveChangesAsync(ct);
        return ToResponse(item);
    }

    public async Task<bool> DeleteTransactionAsync(Guid userId, Guid id, CancellationToken ct)
    {
        var item = await database.Transactions
            .SingleOrDefaultAsync(value => value.Id == id && value.UserId == userId, ct);
        if (item is null) return false;
        database.Transactions.Remove(item);
        await database.SaveChangesAsync(ct);
        return true;
    }

    public async Task<IReadOnlyList<BudgetResponse>> GetBudgetsAsync(
        Guid userId,
        string? period,
        CancellationToken ct)
    {
        var query = database.Budgets.AsNoTracking().Where(item => item.UserId == userId);
        if (!string.IsNullOrWhiteSpace(period))
        {
            query = query.Where(item => item.Period == period);
        }
        return await query.OrderByDescending(item => item.Period)
            .ThenBy(item => item.Category)
            .Select(item => ToResponse(item))
            .ToListAsync(ct);
    }

    public async Task<BudgetResponse?> CreateBudgetAsync(
        Guid userId,
        CreateBudgetRequest request,
        CancellationToken ct)
    {
        var exists = await database.Budgets.AnyAsync(
            item => item.UserId == userId &&
                    item.Category == request.Category &&
                    item.Period == request.Period,
            ct);
        if (exists) return null;

        var item = new FinanceBudget { Id = Guid.NewGuid(), UserId = userId };
        Apply(item, request);
        database.Budgets.Add(item);
        try
        {
            await database.SaveChangesAsync(ct);
        }
        catch (DbUpdateException exception) when (IsUniqueViolation(exception))
        {
            database.Entry(item).State = EntityState.Detached;
            return null;
        }
        return ToResponse(item);
    }

    public async Task<BudgetResponse?> UpdateBudgetAsync(
        Guid userId,
        Guid id,
        CreateBudgetRequest request,
        CancellationToken ct)
    {
        var item = await database.Budgets
            .SingleOrDefaultAsync(value => value.Id == id && value.UserId == userId, ct);
        if (item is null) return null;
        var duplicate = await database.Budgets.AnyAsync(
            value => value.UserId == userId &&
                     value.Id != id &&
                     value.Category == request.Category &&
                     value.Period == request.Period,
            ct);
        if (duplicate) return null;
        Apply(item, request);
        try
        {
            await database.SaveChangesAsync(ct);
        }
        catch (DbUpdateException exception) when (IsUniqueViolation(exception))
        {
            database.Entry(item).State = EntityState.Detached;
            return null;
        }
        return ToResponse(item);
    }

    public async Task<bool> DeleteBudgetAsync(Guid userId, Guid id, CancellationToken ct)
    {
        var item = await database.Budgets
            .SingleOrDefaultAsync(value => value.Id == id && value.UserId == userId, ct);
        if (item is null) return false;
        database.Budgets.Remove(item);
        await database.SaveChangesAsync(ct);
        return true;
    }

    public async Task<IReadOnlyList<GoalResponse>> GetGoalsAsync(Guid userId, CancellationToken ct) =>
        await database.Goals.AsNoTracking()
            .Where(item => item.UserId == userId)
            .OrderBy(item => item.TargetDate)
            .Select(item => ToResponse(item))
            .ToListAsync(ct);

    public async Task<GoalResponse> CreateGoalAsync(
        Guid userId,
        CreateGoalRequest request,
        CancellationToken ct)
    {
        var item = new FinanceGoal { Id = Guid.NewGuid(), UserId = userId };
        Apply(item, request);
        database.Goals.Add(item);
        await database.SaveChangesAsync(ct);
        return ToResponse(item);
    }

    public async Task<GoalResponse?> UpdateGoalAsync(
        Guid userId,
        Guid id,
        CreateGoalRequest request,
        CancellationToken ct)
    {
        var item = await database.Goals
            .SingleOrDefaultAsync(value => value.Id == id && value.UserId == userId, ct);
        if (item is null) return null;
        Apply(item, request);
        await database.SaveChangesAsync(ct);
        return ToResponse(item);
    }

    public async Task<bool> DeleteGoalAsync(Guid userId, Guid id, CancellationToken ct)
    {
        var item = await database.Goals
            .SingleOrDefaultAsync(value => value.Id == id && value.UserId == userId, ct);
        if (item is null) return false;
        database.Goals.Remove(item);
        await database.SaveChangesAsync(ct);
        return true;
    }

    private static void Apply(FinanceTransaction item, CreateTransactionRequest request)
    {
        item.Title = request.Title.Trim();
        item.Amount = request.Amount;
        item.Type = request.Type;
        item.Category = request.Category.Trim();
        item.PaymentMethod = request.PaymentMethod.Trim();
        item.Date = request.Date.ToUniversalTime();
        item.IsRecurring = request.IsRecurring;
        item.Note = string.IsNullOrWhiteSpace(request.Note) ? null : request.Note.Trim();
        item.Frequency = request.Frequency;
        item.CollectionDay = request.CollectionDay;
        item.AutoRegister = request.AutoRegister;
        item.IsNetAmount = request.IsNetAmount;
        item.GrossAmount = request.GrossAmount;
    }

    private static void Apply(FinanceBudget item, CreateBudgetRequest request)
    {
        item.Category = request.Category.Trim();
        item.Period = request.Period;
        item.LimitAmount = request.LimitAmount;
    }

    private static void Apply(FinanceGoal item, CreateGoalRequest request)
    {
        item.Title = request.Title.Trim();
        item.CurrentAmount = request.CurrentAmount;
        item.TargetAmount = request.TargetAmount;
        item.TargetDate = request.TargetDate.ToUniversalTime();
        item.Type = request.Type;
        item.MonthlyAmount = request.MonthlyAmount;
        item.AnnualInterestRate = request.AnnualInterestRate;
    }

    private static TransactionResponse ToResponse(FinanceTransaction item) =>
        new(item.Id, item.Title, item.Amount, item.Type, item.Category,
            item.PaymentMethod, item.Date, item.IsRecurring, item.Note,
            item.Frequency, item.CollectionDay, item.AutoRegister,
            item.IsNetAmount, item.GrossAmount);

    private static BudgetResponse ToResponse(FinanceBudget item) =>
        new(item.Id, item.Category, item.Period, item.LimitAmount);

    private static GoalResponse ToResponse(FinanceGoal item) =>
        new(item.Id, item.Title, item.CurrentAmount, item.TargetAmount,
            item.TargetDate, item.Type, item.MonthlyAmount, item.AnnualInterestRate);

    private static bool IsUniqueViolation(DbUpdateException exception) =>
        exception.InnerException is PostgresException
        {
            SqlState: PostgresErrorCodes.UniqueViolation,
        };
}
