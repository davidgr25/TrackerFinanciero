using Finanzas.Api.Models;
using Microsoft.EntityFrameworkCore;

namespace Finanzas.Api.Data;

public sealed class FinanceDbContext(DbContextOptions<FinanceDbContext> options)
    : DbContext(options)
{
    public DbSet<FinanceUser> Users => Set<FinanceUser>();
    public DbSet<FinanceTransaction> Transactions => Set<FinanceTransaction>();
    public DbSet<FinanceBudget> Budgets => Set<FinanceBudget>();
    public DbSet<FinanceGoal> Goals => Set<FinanceGoal>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.Entity<FinanceUser>(entity =>
        {
            entity.HasKey(user => user.Id);
            entity.Property(user => user.Email).HasMaxLength(320).IsRequired();
            entity.Property(user => user.NormalizedEmail).HasMaxLength(320).IsRequired();
            entity.Property(user => user.DisplayName).HasMaxLength(100).IsRequired();
            entity.Property(user => user.PasswordHash).IsRequired();
            entity.HasIndex(user => user.NormalizedEmail).IsUnique();
        });

        modelBuilder.Entity<FinanceTransaction>(entity =>
        {
            entity.HasKey(transaction => transaction.Id);
            entity.Property(transaction => transaction.Title).HasMaxLength(160).IsRequired();
            entity.Property(transaction => transaction.Amount).HasPrecision(18, 2);
            entity.Property(transaction => transaction.Type).HasMaxLength(10).IsRequired();
            entity.Property(transaction => transaction.Category).HasMaxLength(80).IsRequired();
            entity.Property(transaction => transaction.PaymentMethod).HasMaxLength(80).IsRequired();
            entity.Property(transaction => transaction.Note).HasMaxLength(500);
            entity.Property(transaction => transaction.Frequency).HasMaxLength(40).IsRequired();
            entity.Property(transaction => transaction.CollectionDay).HasMaxLength(40).IsRequired();
            entity.Property(transaction => transaction.GrossAmount).HasPrecision(18, 2);
            entity.HasOne<FinanceUser>()
                .WithMany()
                .HasForeignKey(transaction => transaction.UserId)
                .OnDelete(DeleteBehavior.Cascade);
            entity.HasIndex(transaction => new { transaction.UserId, transaction.Date });
        });

        modelBuilder.Entity<FinanceBudget>(entity =>
        {
            entity.HasKey(budget => budget.Id);
            entity.Property(budget => budget.Category).HasMaxLength(80).IsRequired();
            entity.Property(budget => budget.Period).HasMaxLength(7).IsRequired();
            entity.Property(budget => budget.LimitAmount).HasPrecision(18, 2);
            entity.HasOne<FinanceUser>()
                .WithMany()
                .HasForeignKey(budget => budget.UserId)
                .OnDelete(DeleteBehavior.Cascade);
            entity.HasIndex(budget => new { budget.UserId, budget.Category, budget.Period })
                .IsUnique();
        });

        modelBuilder.Entity<FinanceGoal>(entity =>
        {
            entity.HasKey(goal => goal.Id);
            entity.Property(goal => goal.Title).HasMaxLength(160).IsRequired();
            entity.Property(goal => goal.CurrentAmount).HasPrecision(18, 2);
            entity.Property(goal => goal.TargetAmount).HasPrecision(18, 2);
            entity.Property(goal => goal.Type).HasMaxLength(10).IsRequired();
            entity.Property(goal => goal.MonthlyAmount).HasPrecision(18, 2);
            entity.Property(goal => goal.AnnualInterestRate).HasPrecision(7, 4);
            entity.HasOne<FinanceUser>()
                .WithMany()
                .HasForeignKey(goal => goal.UserId)
                .OnDelete(DeleteBehavior.Cascade);
        });
    }
}
