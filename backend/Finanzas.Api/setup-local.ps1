$ErrorActionPreference = 'Stop'

$databaseName = Read-Host 'Nombre de la base de datos PostgreSQL [finanzas_app]'
if ([string]::IsNullOrWhiteSpace($databaseName)) {
    $databaseName = 'finanzas_app'
}

$databaseUser = Read-Host 'Usuario PostgreSQL [finanzas_app]'
if ([string]::IsNullOrWhiteSpace($databaseUser)) {
    $databaseUser = 'finanzas_app'
}

$databaseHost = Read-Host 'Host PostgreSQL [localhost]'
if ([string]::IsNullOrWhiteSpace($databaseHost)) {
    $databaseHost = 'localhost'
}

$databasePort = Read-Host 'Puerto PostgreSQL [5432]'
if ([string]::IsNullOrWhiteSpace($databasePort)) {
    $databasePort = '5432'
}

$securePassword = Read-Host 'Contraseña PostgreSQL (no se mostrará)' -AsSecureString
$passwordPointer = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword)
try {
    $databasePassword = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($passwordPointer)
}
finally {
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($passwordPointer)
}

$randomBytes = New-Object byte[] 64
$randomGenerator = [Security.Cryptography.RandomNumberGenerator]::Create()
try {
    $randomGenerator.GetBytes($randomBytes)
}
finally {
    $randomGenerator.Dispose()
}
$signingKey = [Convert]::ToBase64String($randomBytes)

$projectDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$projectFile = Join-Path $projectDirectory 'Finanzas.Api.csproj'
[xml]$project = Get-Content -Raw $projectFile
$userSecretsId = $project.Project.PropertyGroup.UserSecretsId
if ([string]::IsNullOrWhiteSpace($userSecretsId)) {
    throw 'No se encontró UserSecretsId en Finanzas.Api.csproj.'
}

$secretsDirectory = Join-Path $env:APPDATA "Microsoft\UserSecrets\$userSecretsId"
New-Item -ItemType Directory -Force -Path $secretsDirectory | Out-Null
$secretsFile = Join-Path $secretsDirectory 'secrets.json'
$connection = New-Object System.Data.Common.DbConnectionStringBuilder
$connection['Host'] = $databaseHost
$connection['Port'] = $databasePort
$connection['Database'] = $databaseName
$connection['Username'] = $databaseUser
$connection['Password'] = $databasePassword
$secrets = @{
    ConnectionStrings = @{
        FinanceDatabase = $connection.ConnectionString
    }
    Jwt = @{
        SigningKey = $signingKey
    }
}
$secrets | ConvertTo-Json -Depth 4 | Set-Content -Encoding utf8 $secretsFile

$databasePassword = $null
$securePassword.Dispose()
Write-Host 'Configuración guardada en .NET User Secrets, fuera del repositorio.'
Write-Host 'Ahora inicia la API con: dotnet run --launch-profile http'
