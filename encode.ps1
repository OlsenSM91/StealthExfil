param (
    [Parameter(Mandatory = $true)]
    [string]$InputFilePath,

    [string]$DnsDomain = "google.com",
    [string]$OutputPath = "encoded_bundle.txt"
)

# Validate file exists
if (-not (Test-Path $InputFilePath)) {
    Write-Error "File not found: $InputFilePath"
    exit 1
}

# Read and hex-encode file
$bytes = [System.IO.File]::ReadAllBytes($InputFilePath)
$hexData = ($bytes | ForEach-Object { $_.ToString("x2") }) -join ""
$filename = [System.IO.Path]::GetFileName($InputFilePath)

# Detect MIME type
try {
    Add-Type -AssemblyName System.Web
    $mimeType = [System.Web.MimeMapping]::GetMimeMapping($InputFilePath)
} catch {
    $mimeType = "application/octet-stream"
}

# Query DNS TXT records ONCE
Write-Host "Querying DNS TXT records for $DnsDomain ..."
$txtRecords = Resolve-DnsName -Name $DnsDomain -Type TXT |
    Select-Object -ExpandProperty Strings |
    ForEach-Object { ($_ -replace '[^a-fA-F0-9]', '') } |
    Where-Object { $_.Length -gt 0 }

$dnsRoad = ($txtRecords -join "").ToLower()

if ($dnsRoad.Length -lt 16) {
    Write-Error "Not enough usable characters in DNS TXT records to encode."
    exit 1
}

# Build a one-time static mapping: hex char => first index in dnsRoad
$map = @{}
foreach ($char in "0123456789abcdef".ToCharArray()) {
    $idx = $dnsRoad.IndexOf($char)
    if ($idx -lt 0) {
        Write-Error "Hex char '$char' not found in DNS TXT content."
        exit 1
    }
    $map[$char] = $idx
}

# Encode file using prebuilt map (no IndexOf inside loop = fast)
Write-Host "Encoding hex data..."
$encodedIndexes = for ($i = 0; $i -lt $hexData.Length; $i++) {
    $char = $hexData[$i]
    $map[$char]
}

# Build JSON object
$bundle = @{
    o = $filename         # original_filename
    m = $mimeType         # mime_type
    d = $DnsDomain        # dns_domain
    r = $dnsRoad          # dns_road
    i = ($encodedIndexes -join ",") # index map
}

# Convert to JSON and Base64
$json     = $bundle | ConvertTo-Json -Compress
$bytes    = [System.Text.Encoding]::UTF8.GetBytes($json)
$base64   = [Convert]::ToBase64String($bytes)

Set-Content -Path $OutputPath -Value $base64 -Encoding ASCII

Write-Host "Encoding complete."
Write-Host "Output written to: $OutputPath"