# Sobe o TennisHub para a apresentação: banco, migrations, dados de exemplo, build do app e API.
# Uso: .\demo.ps1 [--reset] [--skip-build]
# Se o Windows bloquear scripts: powershell -ExecutionPolicy Bypass -File .\demo.ps1
$ErrorActionPreference = 'Stop'
Push-Location (Join-Path $PSScriptRoot 'api')
try {
  if (-not (Test-Path '.env')) {
    Write-Host 'ERRO: crie api/.env a partir de api/.env.example antes (veja o README).' -ForegroundColor Red
    exit 1
  }
  if (-not (Test-Path 'node_modules')) {
    Write-Host 'Instalando as dependências da API (só na primeira vez)...'
    npm ci
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
  }

  npm run demo -- @args
  exit $LASTEXITCODE
}
finally {
  Pop-Location
}
