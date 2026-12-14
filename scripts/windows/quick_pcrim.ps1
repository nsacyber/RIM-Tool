<#
.SYNOPSIS
    Enhanced PowerShell utility for NSA RIM-Tool.
    Generates a 3-tier OpenSSL PKI chain, builds a signed Base RIM,
    and executes a cryptographic signature verification.
#>
param(
    [string]$OutFile,
    [string]$ConfigFile,
    [string]$SupportRim,
    [switch]$SkipPKIGen,
	[switch]$h
)
# Function to display the help statement
function Show-Help {
    Write-Host "`n=== SCRIPT HELP MENU ===" -ForegroundColor Cyan
    Write-Host "Usage:"
    Write-Host "  .\quick_rim.ps1 -OutFile <value> -ConfigFile <value> -SupportRim <value>" -ForegroundColor Yellow
    Write-Host "`nOptions:"
    Write-Host "  -h           Show this help message." -ForegroundColor Yellow
    Write-Host "  -OutFile     (Required) Filename of BaseRIm to create." -ForegroundColor Yellow
    Write-Host "  -ConfigFile  (Optional) Filename of  RIM Tools (json) Configuration File (defualt provided)." -ForegroundColor Yellow
    Write-Host "  -SupportRim  (Optional) Filename of the Windows Measured Boot file. (defaults to last Measured Boot file)" -ForegroundColor Yellow
  
    Write-Host "========================`n"
}
# Check if the user explicitly asked for help
if ($h.IsPresent) {
    Show-Help
    Exit
}
# Ceate a tmp directory
if (-not (Test-Path -Path "tmp")) {
    New-Item -ItemType Directory -Path "tmp"
}

# Check if no support RIM was given and grab the latest measured boot file if it was not provided
if ([string]::IsNullOrEmpty($SupportRim)) {
	$LogPath = "C:\Windows\Logs\MeasuredBoot"
	$SupportRim = Get-ChildItem -Path $LogPath -filter "*.log" | 
             Sort-Object CreationTime | 
             Select-Object -Last 1
	if ($SupportRim) {
    Write-Host "Found latest log: $SupportRim" -ForegroundColor Green
    Copy-Item "$LogPath\$SupportRim" -Destination ".\tmp"
    $SupportRim = Join-Path -Path "tmp" -ChildPath $SupportRim
	} else {
    Write-Host "No measured boot logs found in $LogPath." -ForegroundColor Red
	Exit
    }
}
if ([string]::IsNullOrEmpty($ConfigFile)) {	
   $ConfigFile="rim_fields.json"
	Copy-Item -Path "$ConfigFile" -Destination "tmp\$ConfigFile"
    $ConfigFile = Join-Path -Path "tmp" -ChildPath $ConfigFile
    Write-Host "Using defualt config file: $($ConfigFile.FullName)" -ForegroundColor Green
}

# Check if any of the 3 main parameters are missing or empty
if ([string]::IsNullOrEmpty($OutFile) -or [string]::IsNullOrEmpty($ConfigFile)) {
    $SystemInfo = Get-CimInstance -ClassName Win32_ComputerSystem
    $Manufacturer = $SystemInfo.Manufacturer
    $Model = $SystemInfo.Model
    $Outfile = @($Manufacturer, $Model, 1, "swidtag") -join "."
    $SupportRimOut= @($Manufacturer, $Model, 1, "rimel") -join "."
    Write-Host "Preparing $Outfile" -ForegroundColor Cyan
}

# Replace Maufacturer and Model in Config File
(Get-Content -Path "$ConfigFile" -Raw).Replace("Example.com", $Manufacturer) | Set-Content -Path "$ConfigFile" -NoNewline
(Get-Content -Path "$ConfigFile" -Raw).Replace("ProductA", $Model) | Set-Content -Path "$ConfigFile" -NoNewline


# --- 1. CONFIGURATION & ENVIRONMENT VALIDATION ---
$JarPath = Get-ChildItem (Get-Location) "rim-tool*.jar"

if (-not (Test-Path $JarPath)) {
    Write-Error "Error: Compiled JAR file not found at $JarPath."
    Exit 1
}

# Verify OpenSSL availability
if (-not (Get-Command openssl -ErrorAction SilentlyContinue)) {
    Write-Error "Error: OpenSSL executable not found in your system PATH."
    Exit 1
}

# Crypto paths
$CryptoDir     = New-Item -ItemType Directory -Force -Path "pki"
$RootKey       = Join-Path $CryptoDir "rootCA.key"
$RootCert      = Join-Path $CryptoDir "rootCA.crt"
$SubKey        = Join-Path $CryptoDir "subCA.key"
$SubCsr       = Join-Path $CryptoDir "subCA.csr"
$SubCert       = Join-Path $CryptoDir "subCA.crt"
$SignKey       = Join-Path $CryptoDir "signing.key"
$SignCsr       = Join-Path $CryptoDir "signing.csr"
$SignCert      = Join-Path $CryptoDir "signing.crt"
$CertChainFile = Join-Path $CryptoDir "cert_chain.pem"

# --- 2. AUTOMATED OPENSSL THREE-TIER PKI GENERATION ---
if (-not $SkipPKIGen) {
    Write-Host ">>> Generating 3-Tier PKI Infrastructure via OpenSSL..." -ForegroundColor Cyan

    # Step A: Root Certificate Authority (Self-Signed)
    if (-not (Test-Path -Path $RootCert -PathType Leaf)) {
      Write-Host " [1/3] Creating Root CA..." -ForegroundColor Gray
      & openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:4096 -out $RootKey
      & openssl req -x509 -new -nodes -key $RootKey -sha256 -days 3650 -subj "/C=US/O=Enterprise/CN=RootCA" -out $RootCert
    } else {
    Write-Host "$RootCert already exists. Skipping over."
    }

    # Step B: Subordinate (Intermediate) CA
    if (-not (Test-Path -Path $SubKey -PathType Leaf)) {
      Write-Host " [2/3] Creating Subordinate CA..." -ForegroundColor Gray
      & openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:3072 -out $SubKey
      & openssl req -new -key $SubKey -subj "/C=US/O=Enterprise/CN=SubordinateCA" -out $SubCsr
    
      # Sign Subordinate with Root
      $SubArgs = @("x509", "-req", "-in", $SubCsr, "-CA", $RootCert, "-CAkey", $RootKey, "-CAcreateserial", "-out", $SubCert, "-days", 1825, "-sha256")
      & openssl @SubArgs
    } else {
        Write-Host "$SubKey already exists. Skipping over."
    }
    # Step C: Final RIM Signing Certificate
    if (-not (Test-Path -Path $SignCert -PathType Leaf)) {
      Write-Host " [3/3] Creating RIM Signing Certificate..." -ForegroundColor Gray
      & openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out $SignKey
      & openssl req -new -key $SignKey -subj "/C=US/O=Enterprise/CN=RimSigningCert" -out $SignCsr
    
      # Sign End-Entity with Subordinate CA
      $SignArgs = @("x509", "-req", "-in", $SignCsr, "-CA", $SubCert, "-CAkey", $SubKey, "-CAcreateserial", "-out", $SignCert, "-days", 365, "-sha256")
      & openssl @SignArgs
    } else {
        Write-Host "$SignCert already exists. Skipping over."
    }
    # Step D: Construct PEM Certificate Chain file
    # Format: Leaf/Signing -> Subordinate -> Root CA
    if (-not (Test-Path -Path $CertChainFile -PathType Leaf)) {
      Write-Host "Combining certificates into PEM chain structure..." -ForegroundColor Gray
      Get-Content $SignCert, $SubCert, $RootCert | Set-Content $CertChainFile 
      Write-Host "PKI Generation Complete. Chain saved to: $CertChainFile" -ForegroundColor Green
     } else {
        Write-Host "$CertChainFile already exists. Skipping over."
    }
}

# Mocking dummy configuration files if they don't exist for runtime safety
#if (-not (Test-Path $ConfigFile)) { Set-Content -Path $ConfigFile -Value '{"manufacturer": "TestLab", "model": "vPC"}' }
#if (-not (Test-Path $BaseRim))    { Set-Content -Path $BaseRim    -Value '<BaseRIM xmlns="http://iso.org"></BaseRIM>' }

# --- 3. BASE RIM CREATION & SIGNING EMBEDDING ---
Write-Host ">>> Creating and Signing Base RIM via RIM-Tool..." -ForegroundColor Cyan

$CreateArgs = @(
    "create",
	"-r pcrim",
	"-c", (Resolve-Path $ConfigFile).Path,
	"-l", (Resolve-Path "$SupportRim").Path,
    "-p", (Resolve-Path $SignCert).Path,
    "-k", (Resolve-Path $SignKey).Path,
    "-o", $OutFile
)

Write-Host  "java -jar $JarPath $CreateArgs" 

#& java -jar $JarPath $CreateArgs
& java -jar $JarPath "create" "-r" "pcrim" "-c" "$ConfigFile" "-l" "$SupportRim" "-p" "$SignCert" "-k" "$SignKey" "-o" "$OutFile" 


if ($LASTEXITCODE -ne 0) {
    Write-Error "Error: Failed to create signed Base RIM."
    Exit $LASTEXITCODE
}

Copy-Item -Path "$SupportRim" -Destination "$SupportRimOut"
Write-Host "Successfully generated signed Base RIM: $OutFile" -ForegroundColor Green

# --- 4. CRYPTOGRAPHIC VERIFICATION PIPELINE ---
Write-Host ">>> Performing Cryptographic Verification of the Generated RIM..." -ForegroundColor Cyan

# The RIM-Tool CLI uses the 'verify' command along with either a signing certificate or trusted cert chain to validate structures.
$VerifyArgs = @(
    "verify",
    "-p", (Resolve-Path "$CertChainFile").Path,
    "--in", (Resolve-Path $OutFile).Path
)

Write-Host  "java -jar $JarPath  $VerifyArgs "

# Execute verification and capture stdout/stderr pipelines
#$VerificationOutput = & java -jar $JarPath $VerifyArgs
$VerificationOutput = & java -jar $JarPath "verify"  "-r" "pcrim" "-p" (Resolve-Path "$CertChainFile").Path  "--in" (Resolve-Path $OutFile).Path

if ($LASTEXITCODE -ne 0) {
    Write-Error "Error: Failed to Verify the signed Base RIM."
	Write-Host "Error was: $VerificationOutput"
    Exit $LASTEXITCODE
}
Write-Host "Successfully generated signed Base RIM: $OutFile" -ForegroundColor Green

Write-Host "Press any key to continue..." -NoNewline
$null = [System.Console]::ReadKey($true)
Write-Host ""