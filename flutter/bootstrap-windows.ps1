param([Parameter(Mandatory=$true)][string]$Destination)
$ErrorActionPreference = 'Stop'
if (Test-Path $Destination) { throw 'Choose a new destination' }
flutter create --no-pub --platforms=windows --org ua.payalnik --project-name starlink_toolbox $Destination
if ($LASTEXITCODE -ne 0) { throw 'flutter create failed' }
Copy-Item "$PSScriptRoot/pubspec.yaml" "$Destination/pubspec.yaml" -Force
Copy-Item "$PSScriptRoot/lib/*.dart" "$Destination/lib/" -Force
Copy-Item "$PSScriptRoot/test/*.dart" "$Destination/test/" -Force
$main = Join-Path $Destination 'windows/runner/main.cpp'
$content = Get-Content $main -Raw
$content = $content.Replace('L"starlink_toolbox"', 'L"STARLINK TOOLBOX"')
Set-Content -Path $main -Value $content -Encoding utf8
Push-Location $Destination
try {
  flutter pub get
  if ($LASTEXITCODE -ne 0) { throw 'flutter pub get failed' }
  flutter analyze --no-fatal-infos
  if ($LASTEXITCODE -ne 0) { throw 'flutter analyze failed' }
  flutter test
  if ($LASTEXITCODE -ne 0) { throw 'flutter test failed' }
} finally { Pop-Location }
