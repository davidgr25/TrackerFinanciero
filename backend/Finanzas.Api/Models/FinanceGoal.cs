namespace Finanzas.Api.Models;

public sealed class FinanceGoal
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string Title { get; set; } = string.Empty;
    public decimal CurrentAmount { get; set; }
    public decimal TargetAmount { get; set; }
    public DateTimeOffset TargetDate { get; set; }
    public string Type { get; set; } = "ahorro";
    public decimal MonthlyAmount { get; set; }
    public decimal AnnualInterestRate { get; set; }
}
