$ErrorActionPreference = 'Stop'
$base = "http://localhost:5119/api/v1/parse-content"
$tmpdir = "C:\Users\dajam\AppData\Local\Temp\opencode"

function B64([string]$s) { [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($s)) }

function Post-Raw([string]$label, [string]$rawJson) {
    $tmp = Join-Path $tmpdir ("hdp_req_" + [guid]::NewGuid().ToString('N') + ".json")
    [IO.File]::WriteAllText($tmp, $rawJson, [Text.UTF8Encoding]::new($false))
    $resp = curl.exe -s -L -k -w "`n%{http_code}" -X POST $base -H "Content-Type: application/json" --data-binary "@$tmp"
    Remove-Item $tmp -ErrorAction SilentlyContinue
    $lines = @($resp -split "`n")
    $code = $lines[-1].Trim()
    $bodyOut = ($lines[0..($lines.Count - 2)] -join "").Trim()
    if ($bodyOut.Length -gt 200) { $bodyOut = $bodyOut.Substring(0, 200) + "...[truncated]" }
    "{0,-48} HTTP {1}`n{2,-48} body  {3}" -f $label, $code, "", $bodyOut
}

function Post-Test([string]$label, $type, $content) {
    $body = @{ type = $type; content = $content } | ConvertTo-Json -Compress
    Post-Raw $label $body
}

$sep = "=" * 100
Write-Output $sep
Write-Output "== VALID CSV (passing data) =="
Write-Output $sep

Post-Test "CSV: normal 2 rows" "CSV" (B64 "name,age,city`nAlice,30,NYC`nBob,25,LA")
Post-Test "CSV: header only (no data rows)" "CSV" (B64 "name,age,city")
Post-Test "CSV: empty content" "CSV" ""
Post-Test "CSV: blank lines only" "CSV" (B64 "`n`n`n")
Post-Test "CSV: ragged row (fewer values -> null)" "CSV" (B64 "name,age,city`nAlice,30`nBob")
Post-Test "CSV: row with extra values (ignored)" "CSV" (B64 "name,age`nAlice,30,extrajunk,more")
Post-Test "CSV: whitespace around headers/values" "CSV" (B64 " name , age `n Alice , 30 ")
Post-Test "CSV: single data row" "CSV" (B64 "name,age`nAlice,30")
Post-Test "CSV: empty header value" "CSV" (B64 "name,,city`nAlice,30,NYC")
Post-Test "CSV: empty trailing value" "CSV" (B64 "name,age`nAlice,")

Write-Output ""
Write-Output $sep
Write-Output "== VALID INTERNAL_JSON (passing data) =="
Write-Output $sep
Write-Output ""

Post-Test "JSON: normal array of objects" "INTERNAL_JSON" (B64 '[{"name":"Alice","age":30},{"name":"Bob","age":25}]')
Post-Test "JSON: empty array" "INTERNAL_JSON" (B64 '[]')
Post-Test "JSON: array with empty object" "INTERNAL_JSON" (B64 '[{}]')
Post-Test "JSON: array with one object" "INTERNAL_JSON" (B64 '[{"a":1}]')
Post-Test "JSON: array with null values" "INTERNAL_JSON" (B64 '[{"a":null,"b":"x"}]')
Post-Test "JSON: whitespace padded array" "INTERNAL_JSON" (B64 '  [ {"x" : 1} ]  ')
Post-Test "JSON: empty content" "INTERNAL_JSON" ""

Write-Output ""
Write-Output $sep
Write-Output "== WRONG TYPE =="
Write-Output $sep
Write-Output ""

Post-Test "Type: XML (unsupported)" "XML" (B64 "anything")
Post-Test "Type: json (lowercase, case-sensitive)" "json" (B64 "[]")
Post-Test "Type: 'CSV ' (trailing space)" "CSV " (B64 "a,b`n1,2")
Post-Test "Type: empty string" "" (B64 "a,b`n1,2")
Post-Test "Type: null" $null "aGVsbG8="
Post-Test "Type: numeric string '1'" "1" (B64 "[]")

Write-Output ""
Write-Output $sep
Write-Output "== GOOD TYPE, WRONG DATA =="
Write-Output $sep
Write-Output ""

Post-Test "CSV: content not valid base64" "CSV" "!!!not-base64!!!"
Post-Test "CSV: content with spaces (bad b64)" "CSV" "no t base64"
Post-Test "INTERNAL_JSON: content not valid base64" "INTERNAL_JSON" "!!!not-base64!!!"
Post-Test "INTERNAL_JSON: decodes to object not array" "INTERNAL_JSON" (B64 '{"foo":"bar"}')
Post-Test "INTERNAL_JSON: decodes to scalar number" "INTERNAL_JSON" (B64 '123')
Post-Test "INTERNAL_JSON: decodes to string" "INTERNAL_JSON" (B64 '"hello"')
Post-Test "INTERNAL_JSON: decodes to invalid JSON text" "INTERNAL_JSON" (B64 'hello')
Post-Test "INTERNAL_JSON: array with non-object element" "INTERNAL_JSON" (B64 '[1,2,3]')
Post-Test "INTERNAL_JSON: array with string element" "INTERNAL_JSON" (B64 '["x"]')
Post-Test "INTERNAL_JSON: array with nested array element" "INTERNAL_JSON" (B64 '[[1,2]]')
Post-Test "CSV: content null (ArgumentNullException)" "CSV" $null
Post-Test "INTERNAL_JSON: content null (ArgumentNullException)" "INTERNAL_JSON" $null

Write-Output ""
Write-Output $sep
Write-Output "== FRAMEWORK / BINDING EDGE CASES =="
Write-Output $sep
Write-Output ""

Post-Raw "Empty body (no JSON)" ""
Post-Raw "Body is 'null'" "null"
Post-Raw "Body is primitive JSON" "42"
Post-Raw "Body missing 'content' field" '{"type":"CSV"}'
Post-Raw "Body missing 'type' field" '{"content":"YQ=="}'
Post-Raw "Body with unknown extra fields" '{"type":"CSV","content":"YQ==","junk":123}'
Post-Raw "Content type is array instead of string" '{"type":"CSV","content":["a","b"]}'
Post-Raw "Type is number in JSON" '{"type":5,"content":"YQ=="}'
