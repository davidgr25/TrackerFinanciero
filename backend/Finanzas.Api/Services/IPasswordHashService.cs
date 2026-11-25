namespace Finanzas.Api.Services;

public interface IPasswordHashService
{
    string Hash(string password);
    bool Verify(string password, string encodedHash);
}
