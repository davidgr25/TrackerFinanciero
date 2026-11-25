namespace Finanzas.Api.Models;

public sealed class FinanceTransaction
{
    public Guid Id { get; set; }
    public Guid UserId { get; set; }
    public string Title { get; set; } = string.Empty;
    public decimal Amount { get; set; }
    public string Type { get; set; } = string.Empty;
    public string Category { get; set; } = string.Empty;
    public string PaymentMethod { get; set; } = string.Empty;
    public DateTimeOffset Date { get; set; }
    public bool IsRecurring { get; set; }
    public string? Note { get; set; }
    public string Frequency { get; set; } = "Único / Eventual";
    public string CollectionDay { get; set; } = string.Empty;
    public bool AutoRegister { get; set; }
    public bool IsNetAmount { get; set; } = true;
    public decimal? GrossAmount { get; set; }
}
