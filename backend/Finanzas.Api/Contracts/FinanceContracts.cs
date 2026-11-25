using System.ComponentModel.DataAnnotations;

namespace Finanzas.Api.Contracts;

/// <summary>Data required to create a transaction.</summary>
public sealed record CreateTransactionRequest : IValidatableObject
{
    /// <summary>Transaction title.</summary>
    [Required, StringLength(160, MinimumLength = 1)]
    public required string Title { get; init; }

    /// <summary>Positive transaction amount.</summary>
    [Range(typeof(decimal), "0.01", "9999999999999999")]
    public required decimal Amount { get; init; }

    /// <summary>Transaction type: gasto or ingreso.</summary>
    [Required, RegularExpression("^(gasto|ingreso)$")]
    public required string Type { get; init; }

    /// <summary>Transaction category.</summary>
    [Required, StringLength(80)]
    public required string Category { get; init; }

    /// <summary>Payment method.</summary>
    [Required, StringLength(80)]
    public required string PaymentMethod { get; init; }

    /// <summary>Transaction date and UTC offset.</summary>
    public required DateTimeOffset Date { get; init; }

    /// <summary>Whether the transaction is recurring.</summary>
    public bool IsRecurring { get; init; }

    /// <summary>Optional transaction note.</summary>
    [StringLength(500)]
    public string? Note { get; init; }

    /// <summary>Recurrence frequency.</summary>
    [StringLength(40)]
    public string Frequency { get; init; } = "Único / Eventual";

    /// <summary>Expected collection day.</summary>
    [StringLength(40)]
    public string CollectionDay { get; init; } = string.Empty;

    /// <summary>Whether recurring transactions are registered automatically.</summary>
    public bool AutoRegister { get; init; }

    /// <summary>Whether the amount is net of deductions.</summary>
    public bool IsNetAmount { get; init; } = true;

    /// <summary>Gross income amount, when applicable.</summary>
    [Range(typeof(decimal), "0", "9999999999999999")]
    public decimal? GrossAmount { get; init; }

    public IEnumerable<ValidationResult> Validate(ValidationContext validationContext)
    {
        if (Type == "ingreso" &&
            !IsNetAmount &&
            (GrossAmount is null || GrossAmount < Amount))
        {
            yield return new ValidationResult(
                "El monto bruto debe ser igual o mayor al monto recibido.",
                [nameof(GrossAmount)]);
        }
    }
}

/// <summary>Transaction data returned by the API.</summary>
public sealed record TransactionResponse(
    Guid Id,
    string Title,
    decimal Amount,
    string Type,
    string Category,
    string PaymentMethod,
    DateTimeOffset Date,
    bool IsRecurring,
    string? Note,
    string Frequency,
    string CollectionDay,
    bool AutoRegister,
    bool IsNetAmount,
    decimal? GrossAmount);

/// <summary>Data required to create a monthly budget.</summary>
public sealed record CreateBudgetRequest
{
    /// <summary>Expense category for the budget.</summary>
    [Required, StringLength(80)]
    public required string Category { get; init; }

    /// <summary>Budget period formatted as YYYY-MM.</summary>
    [Required, RegularExpression("^[0-9]{4}-(0[1-9]|1[0-2])$")]
    public required string Period { get; init; }

    /// <summary>Monthly spending limit; zero means no limit.</summary>
    [Range(typeof(decimal), "0", "9999999999999999")]
    public required decimal LimitAmount { get; init; }
}

/// <summary>Monthly budget returned by the API.</summary>
public sealed record BudgetResponse(Guid Id, string Category, string Period, decimal LimitAmount);

/// <summary>Data required to create a savings or debt goal.</summary>
public sealed record CreateGoalRequest
{
    /// <summary>Goal title.</summary>
    [Required, StringLength(160, MinimumLength = 1)]
    public required string Title { get; init; }

    /// <summary>Current saved amount or remaining debt balance.</summary>
    [Range(typeof(decimal), "0", "9999999999999999")]
    public required decimal CurrentAmount { get; init; }

    /// <summary>Target savings or original debt amount.</summary>
    [Range(typeof(decimal), "0.01", "9999999999999999")]
    public required decimal TargetAmount { get; init; }

    /// <summary>Target date including its UTC offset.</summary>
    public required DateTimeOffset TargetDate { get; init; }

    /// <summary>Goal type: ahorro or deuda.</summary>
    [Required, RegularExpression("^(ahorro|deuda)$")]
    public string Type { get; init; } = "ahorro";

    /// <summary>Planned monthly contribution or debt payment.</summary>
    [Range(typeof(decimal), "0", "9999999999999999")]
    public decimal MonthlyAmount { get; init; }

    /// <summary>Annual interest rate as a percentage.</summary>
    [Range(typeof(decimal), "0", "100")]
    public decimal AnnualInterestRate { get; init; }
}

/// <summary>Savings or debt goal returned by the API.</summary>
public sealed record GoalResponse(
    Guid Id,
    string Title,
    decimal CurrentAmount,
    decimal TargetAmount,
    DateTimeOffset TargetDate,
    string Type,
    decimal MonthlyAmount,
    decimal AnnualInterestRate);
