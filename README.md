# Parse Content API

## Requirements

* .NET SDK 10.0 or newer
* PowerShell

## Run the application

```powershell
dotnet restore
dotnet run
```

The API will be available at:

```text
http://localhost:5119
```
## Run integration tests
.\integration_tests.ps1

## Example request

```powershell
$csv = @"
name,age
John,30
Anna,25
"@

$base64 = [Convert]::ToBase64String(
    [System.Text.Encoding]::UTF8.GetBytes($csv)
)

$body = @{
    type = "CSV"
    content = $base64
} | ConvertTo-Json

$response = Invoke-RestMethod `
    -Method Post `
    -Uri "http://localhost:5119/api/v1/parse-content" `
    -ContentType "application/json" `
    -Body $body
    
$response | ConvertTo-Json -Depth 10
```

## Supported content types

* `CSV`
* `INTERNAL_JSON`