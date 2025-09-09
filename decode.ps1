param (
    [Alias("i")]
    [Parameter(Mandatory = $true)]
    [ValidateNotNullOrEmpty()]
    [string]$EncodedFile
)

# Log source
Write-Host "Reading encoded bundle from: $EncodedFile"

# Validate file
if (-not (Test-Path $EncodedFile)) {
    Write-Error "Encoded bundle not found: $EncodedFile"
    exit 1
}

# Determine path to save decoded file
$bundleDir = Split-Path -Parent (Resolve-Path $EncodedFile)

# Read and decode Base64
$base64 = Get-Content $EncodedFile -Raw
try {
    $decodedBytes = [Convert]::FromBase64String($base64)
} catch {
    Write-Error "Invalid Base64 content in bundle."
    exit 1
}

# Decode JSON
$json = [System.Text.Encoding]::UTF8.GetString($decodedBytes)
try {
    $bundle = $json | ConvertFrom-Json
} catch {
    Write-Error "Malformed JSON structure in bundle."
    exit 1
}

# Extract bundle fields (short keys)
$originalFilename = $bundle.o
$mimeType         = $bundle.m
$dnsDomain        = $bundle.d
$dnsRoad          = $bundle.r
$indexMapStr      = $bundle.i

if (-not ($originalFilename -and $dnsDomain -and $dnsRoad -and $indexMapStr)) {
    Write-Error "Missing required fields in bundle. Decode failed."
    exit 1
}

# Re-query DNS TXT records
Write-Host "Re-querying TXT records for $dnsDomain ..."
$liveTxt = Resolve-DnsName -Name $dnsDomain -Type TXT |
    Select-Object -ExpandProperty Strings |
    ForEach-Object { ($_ -replace '[^a-fA-F0-9]', '') } |
    Where-Object { $_.Length -gt 0 }

$liveDnsRoad = ($liveTxt -join "").ToLower()

if ($liveDnsRoad -ne $dnsRoad) {
    Write-Host "Warning: DNS TXT content has changed. Using embedded dns_road from bundle."
}

# Rebuild map of position => hex character
$reverseMap = @{}
for ($i = 0; $i -lt $dnsRoad.Length; $i++) {
    if (-not $reverseMap.ContainsKey($i)) {
        $reverseMap[$i] = $dnsRoad[$i]
    }
}

# Reconstruct hex string from index map
$indexList = $indexMapStr -split "," | ForEach-Object { [int]$_ }
$hexString = ($indexList | ForEach-Object { $reverseMap[$_] }) -join ""

# Convert hex to binary
$bytes = for ($i = 0; $i -lt $hexString.Length; $i += 2) {
    [Convert]::ToByte($hexString.Substring($i, 2), 16)
}

# Write the file
$outputPath = Join-Path $bundleDir "reconstructed_$originalFilename"
[System.IO.File]::WriteAllBytes($outputPath, $bytes)

Write-Host "Reconstructed file saved as: $outputPath"
Write-Host "Detected MIME type: $mimeType"