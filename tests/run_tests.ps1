# Build and run the host tests. tigr_dmiv is taken from TIGR_DMIV, ..\tigr_dmiv or modules\tigr_dmiv.
$root = Split-Path $PSScriptRoot -Parent
$daomai = if ($env:DAOMAI) { $env:DAOMAI } else { 'daomai' }
$places = @($env:TIGR_DMIV, (Join-Path (Split-Path $root -Parent) 'tigr_dmiv'), (Join-Path $root 'modules\tigr_dmiv'))
$dmiv = $places | Where-Object { $_ -and (Test-Path (Join-Path $_ 'dmiv\__init__.tg')) } | Select-Object -First 1
if (-not $dmiv) { Write-Host 'tigr_dmiv not found'; exit 1 }
$exe = Join-Path ([IO.Path]::GetTempPath()) 'tigr_mediacodec_test.exe'
& $daomai build (Join-Path $PSScriptRoot 'test_portable.tg') --path $root --path $dmiv -o $exe
if ($LASTEXITCODE -ne 0) { exit 1 }
& $exe (Join-Path $PSScriptRoot 'data')
exit $LASTEXITCODE
