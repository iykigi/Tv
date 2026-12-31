# Puts a newer copy of the site into the app.
# Usage (PowerShell, inside the kurdish-channels-ios folder):
#   .\scripts\update-web.ps1                      # uses Downloads\kurdish-channels-site.zip
#   .\scripts\update-web.ps1 C:\path\to\site.zip
param([string]$Zip = "$env:USERPROFILE\Downloads\kurdish-channels-site.zip")
$ErrorActionPreference = "Stop"
if (-not (Test-Path $Zip)) { throw "File not found: $Zip" }
$web = Join-Path $PSScriptRoot "..\Web"
if (Test-Path $web) { Remove-Item -Recurse -Force $web }
Expand-Archive -Path $Zip -DestinationPath $web -Force
if (-not (Test-Path (Join-Path $web "index.html"))) { throw "index.html is missing in $Zip" }
Write-Host "Web folder updated from $Zip. Now: git add . ; git commit -m 'Update site' ; git push"
