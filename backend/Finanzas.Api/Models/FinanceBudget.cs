namespace Finanzas.Api.Models;

public sealed class FinanceBudget
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string Category { get; set; } = string.Empty;
    public string Period { get; set; } = string.Empty;
    public decimal LimitAmount { get; set; }
}
