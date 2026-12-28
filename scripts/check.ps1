$ErrorActionPreference = 'Stop'
flutter analyze
if ($LASTEXITCODE -ne 0) { throw 'Flutter analysis failed' }
flutter test
if ($LASTEXITCODE -ne 0) { throw 'Flutter tests failed' }
Push-Location "$PSScriptRoot/../backend"
try {
    & .venv/Scripts/python.exe -m pytest -q
    if ($LASTEXITCODE -ne 0) { throw 'Backend tests failed' }
} finally { Pop-Location }
