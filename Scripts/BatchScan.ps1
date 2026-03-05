# BatchScan.ps1 - Scanare Batch Optimizată cu Extragere Automată
# Scanează mai multe fotografii simultan și le extrage automat folosind OpenCV
# Versiune: 1.0.0

<#
.SYNOPSIS
    Script optimizat pentru scanarea în batch a fotografiilor cu extragere automată

.DESCRIPTION
    Acest script permite scanarea mai multor fotografii simultan pe scanner,
    apoi folosește OpenCV pentru a detecta și extrage automat pozele individuale.
    
    Workflow:
    1. Încarcă setări din scan_defaults.env
    2. Configurează scanner și setări scanare
    3. Scanează fotografii în batch (multiple poze pe scanner)
    4. Extrage automat pozele individuale folosind extract_photos_cv.py
    5. Comprimă și optimizează pozele rezultate

.PARAMETER AlbumFolder
    Numărul albumului (ex: Album1, Album2)

.PARAMETER AlbumName
    Numele albumului (ex: Familie, Vacanta2020)

.PARAMETER StartNumber
    Numărul de la care să înceapă numerotarea pozelor (default: 1)

.PARAMETER AutoExtract
    Activează extragerea automată a pozelor (default: $true)

.PARAMETER MinPhotoArea
    Aria minimă a unei fotografii în pixeli pentru detectare (default: 40000)

.PARAMETER Padding
    Padding în jurul pozelor extrase în pixeli (default: 10)

.EXAMPLE
    .\BatchScan.ps1 -AlbumFolder "Album1" -AlbumName "Familie"
    
.EXAMPLE
    .\BatchScan.ps1 -AlbumFolder "Album2" -AlbumName "Vacanta2020" -StartNumber 25

.NOTES
    Necesită: NAPS2, Python 3.x, OpenCV (pip install opencv-python numpy pillow)
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$AlbumFolder,
    
    [Parameter(Mandatory = $false)]
    [string]$AlbumName,
    
    [Parameter(Mandatory = $false)]
    [int]$StartNumber = 1,
    
    [Parameter(Mandatory = $false)]
    [bool]$AutoExtract = $true,
    
    [Parameter(Mandatory = $false)]
    [int]$MinPhotoArea = 40000,
    
    [Parameter(Mandatory = $false)]
    [int]$Padding = 10
)

# ============================================================================
# FUNCȚII HELPER
# ============================================================================

function Write-Header {
    param([string]$Text)
    Write-Host ""
    Write-Host "╔═══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║  $($Text.PadRight(53))║" -ForegroundColor Cyan
    Write-Host "╚═══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
}

function Write-Step {
    param([string]$Text)
    Write-Host ""
    Write-Host "=== $Text ===" -ForegroundColor Yellow
    Write-Host ""
}

function Write-Success {
    param([string]$Text)
    Write-Host "✓ $Text" -ForegroundColor Green
}

function Write-Info {
    param([string]$Text)
    Write-Host "ℹ $Text" -ForegroundColor Cyan
}

function Write-Warning2 {
    param([string]$Text)
    Write-Host "⚠ $Text" -ForegroundColor Yellow
}

function Write-ErrorMsg {
    param([string]$Text)
    Write-Host "❌ $Text" -ForegroundColor Red
}

function Test-PythonDependencies {
    Write-Info "Verific dependințele Python..."
    
    try {
        $pythonVersion = python --version 2>&1
        Write-Success "Python: $pythonVersion"
    }
    catch {
        Write-ErrorMsg "Python nu este instalat sau nu este în PATH!"
        return $false
    }
    
    # Verifică OpenCV
    $opencvCheck = python -c "import cv2; print(cv2.__version__)" 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Success "OpenCV: v$opencvCheck"
    }
    else {
        Write-Warning2 "OpenCV nu este instalat!"
        Write-Host "Instalează cu: pip install opencv-python numpy pillow" -ForegroundColor Yellow
        return $false
    }
    
    return $true
}

function Invoke-ScanPhoto {
    param(
        [string]$OutputPath,
        [string]$Driver,
        [string]$Device,
        [int]$Dpi,
        [string]$BitDepth,
        [string]$PageSize
    )
    
    $naps2Path = "C:\Program Files\NAPS2\NAPS2.Console.exe"
    
    # Construiește comanda NAPS2
    $naps2Args = @(
        "--driver", $Driver,
        "--device", $Device,
        "--dpi", $Dpi,
        "--bitdepth", $BitDepth,
        "--pagesize", $PageSize,
        "-o", $OutputPath
    )
    
    try {
        Write-Info "Scanare în curs..."
        $process = Start-Process -FilePath $naps2Path -ArgumentList $naps2Args -NoNewWindow -Wait -PassThru
        
        if ($process.ExitCode -eq 0 -and (Test-Path $OutputPath)) {
            $fileSize = (Get-Item $OutputPath).Length / 1MB
            return @{
                Success  = $true
                FilePath = $OutputPath
                SizeMB   = [math]::Round($fileSize, 2)
                Error    = $null
            }
        }
        else {
            return @{
                Success = $false
                Error   = "NAPS2 a eșuat cu codul de ieșire $($process.ExitCode)"
            }
        }
    }
    catch {
        return @{
            Success = $false
            Error   = $_.Exception.Message
        }
    }
}

function Invoke-CompressPNG {
    param([string]$FilePath)
    
    $magickPath = Get-Command magick -ErrorAction SilentlyContinue
    if (-not $magickPath) {
        return @{
            Success          = $false
            CompressionRatio = 0
            Error            = "ImageMagick nu este instalat"
        }
    }
    
    $originalSize = (Get-Item $FilePath).Length
    $tempFile = "$FilePath.tmp.png"
    
    try {
        & magick $FilePath -quality 85 -define png:compression-level=9 $tempFile
        
        if (Test-Path $tempFile) {
            $newSize = (Get-Item $tempFile).Length
            
            if ($newSize -lt $originalSize) {
                Remove-Item $FilePath -Force
                Move-Item $tempFile $FilePath -Force
                
                $ratio = [math]::Round((($originalSize - $newSize) / $originalSize) * 100, 1)
                return @{
                    Success          = $true
                    CompressionRatio = $ratio
                }
            }
            else {
                Remove-Item $tempFile -Force
                return @{
                    Success          = $true
                    CompressionRatio = 0
                }
            }
        }
    }
    catch {
        if (Test-Path $tempFile) {
            Remove-Item $tempFile -Force -ErrorAction SilentlyContinue
        }
        return @{
            Success = $false
            Error   = $_.Exception.Message
        }
    }
}

function Invoke-ExtractPhotos {
    param(
        [string]$InputImage,
        [string]$OutputFolder,
        [string]$AlbumName,
        [int]$StartNumber,
        [int]$MinArea,
        [int]$Padding
    )
    
    $extractScript = Join-Path $PSScriptRoot "extract_photos_cv.py"
    
    if (-not (Test-Path $extractScript)) {
        return @{
            Success     = $false
            PhotosCount = 0
            Error       = "Script-ul extract_photos_cv.py nu a fost găsit"
        }
    }
    
    try {
        Write-Info "Extrag fotografii automat cu OpenCV..."
        
        $pythonArgs = @(
            $extractScript,
            $InputImage,
            "-o", $OutputFolder,
            "-n", $AlbumName,
            "-s", $StartNumber,
            "-m", $MinArea,
            "-p", $Padding
        )
        
        $output = & python @pythonArgs 2>&1
        $output | ForEach-Object { Write-Host $_ }
        
        if ($LASTEXITCODE -eq 0) {
            # Numără pozele extrase
            $extractedPhotos = Get-ChildItem -Path $OutputFolder -Filter "${AlbumName}_p*.png" -ErrorAction SilentlyContinue
            
            return @{
                Success     = $true
                PhotosCount = $extractedPhotos.Count
                Files       = $extractedPhotos
                Error       = $null
            }
        }
        else {
            return @{
                Success     = $false
                PhotosCount = 0
                Error       = "Python script a eșuat cu codul $LASTEXITCODE"
            }
        }
    }
    catch {
        return @{
            Success     = $false
            PhotosCount = 0
            Error       = $_.Exception.Message
        }
    }
}

# ============================================================================
# MAIN SCRIPT
# ============================================================================

Write-Header "BATCH SCAN - Scanare Optimizată cu Extragere Automată"

# Verifică dependințe
Write-Step "VERIFICARE DEPENDINȚE"

# Verifică NAPS2
$naps2Path = "C:\Program Files\NAPS2\NAPS2.Console.exe"
if (-not (Test-Path $naps2Path)) {
    Write-ErrorMsg "NAPS2 nu este instalat la $naps2Path"
    Write-Host "Instalează NAPS2 de la: https://www.naps2.com/" -ForegroundColor Yellow
    exit 1
}
Write-Success "NAPS2 instalat"

# Verifică Python și OpenCV
if ($AutoExtract) {
    if (-not (Test-PythonDependencies)) {
        Write-Warning2 "Dependințele Python lipsesc. Dezactivez extragerea automată."
        $AutoExtract = $false
    }
}

# Încarcă setările default din ENV file
Write-Step "ÎNCĂRCARE SETĂRI"

$envFilePath = Join-Path $PSScriptRoot "scan_defaults.env"
$scanDefaults = @{}

if (Test-Path $envFilePath) {
    try {
        $scanDefaults = Get-Content $envFilePath -Raw | ConvertFrom-Json
        Write-Success "Setări încărcate din scan_defaults.env"
        Write-Host "  Driver: $($scanDefaults.Driver)" -ForegroundColor Gray
        Write-Host "  Device: $($scanDefaults.Device)" -ForegroundColor Gray
        Write-Host "  DPI: $($scanDefaults.DPI)" -ForegroundColor Gray
        Write-Host "  BitDepth: $($scanDefaults.BitDepth)" -ForegroundColor Gray
        Write-Host "  PageSize: $($scanDefaults.PageSize)" -ForegroundColor Gray
    }
    catch {
        Write-Warning2 "Nu am putut încărca setările din ENV file"
        Write-Host "Voi folosi setările default pentru fotografii color." -ForegroundColor Yellow
    }
}
else {
    Write-Warning2 "Fișierul ENV nu există. Voi folosi setările default."
}

# Configurare driver și scanner
Write-Step "PASUL 1: CONFIGURARE DRIVER ȘI SCANNER"

$defaultDriver = if ($scanDefaults.Driver) { $scanDefaults.Driver } else { "twain" }
Write-Host "Drivere disponibile:" -ForegroundColor Gray
Write-Host "  1. TWAIN (recomandat pentru scanere USB)" -ForegroundColor White
Write-Host "  2. WIA (Windows Image Acquisition)" -ForegroundColor White
Write-Host "  3. eSCL (pentru scanere de rețea)" -ForegroundColor White

$driverChoice = Read-Host "Alege driver-ul (1-3, default: 1)"
switch ($driverChoice) {
    '2' { $selectedDriver = "wia" }
    '3' { $selectedDriver = "escl" }
    default { $selectedDriver = $defaultDriver }
}

Write-Success "Driver ales: $selectedDriver"

# Listează dispozitivele
Write-Info "Detectez dispozitivele disponibile..."
$availableDevices = & $naps2Path --driver $selectedDriver --listdevices 2>$null
$devices = $availableDevices | Where-Object { $_ -and $_.Trim() -ne "" }

if ($devices.Count -eq 0) {
    Write-ErrorMsg "Nu s-au găsit dispozitive $selectedDriver disponibile!"
    Write-Host "Verifică că scannerul este conectat și driverul este instalat." -ForegroundColor Yellow
    exit 1
}

Write-Success "Dispozitive găsite:"
for ($i = 0; $i -lt $devices.Count; $i++) {
    Write-Host "  $($i + 1). $($devices[$i])" -ForegroundColor White
}

$defaultDeviceIndex = -1
if ($scanDefaults.Device) {
    for ($i = 0; $i -lt $devices.Count; $i++) {
        if ($devices[$i] -eq $scanDefaults.Device) {
            $defaultDeviceIndex = $i
            break
        }
    }
}

do {
    $deviceChoice = Read-Host "Alege dispozitivul (1-$($devices.Count))$(if ($defaultDeviceIndex -ge 0) { ", default: $($defaultDeviceIndex + 1)" } else { '' })"
    if ([string]::IsNullOrWhiteSpace($deviceChoice) -and $defaultDeviceIndex -ge 0) {
        $deviceIndex = $defaultDeviceIndex
    }
    else {
        $deviceIndex = [int]$deviceChoice - 1
    }
} while ($deviceIndex -lt 0 -or $deviceIndex -ge $devices.Count)

$selectedDevice = $devices[$deviceIndex]
Write-Success "Dispozitiv ales: $selectedDevice"

# Configurare setări scanare
Write-Step "PASUL 2: CONFIGURARE SETĂRI SCANARE"

$defaultDpi = if ($scanDefaults.DPI) { [int]$scanDefaults.DPI } else { 300 }
$defaultBitDepth = if ($scanDefaults.BitDepth) { $scanDefaults.BitDepth } else { "color" }
$defaultPageSize = if ($scanDefaults.PageSize) { $scanDefaults.PageSize } else { "a4" }

Write-Host "Setări recomandate pentru fotografii: 300 DPI, color, A4" -ForegroundColor Gray
Write-Host ""

$dpi = Read-Host "Rezoluție DPI (default: $defaultDpi)"
if ([string]::IsNullOrWhiteSpace($dpi)) { $dpi = $defaultDpi }
$dpi = [int]$dpi

Write-Host "Adâncime culoare:" -ForegroundColor Gray
Write-Host "  1. color (recomandat pentru fotografii)" -ForegroundColor White
Write-Host "  2. grayscale" -ForegroundColor White
Write-Host "  3. blackandwhite" -ForegroundColor White

$bitDepthChoice = Read-Host "Alege (1-3, default: 1)"
switch ($bitDepthChoice) {
    '2' { $bitDepth = "grayscale" }
    '3' { $bitDepth = "blackandwhite" }
    default { $bitDepth = $defaultBitDepth }
}

Write-Host "Dimensiune pagină:" -ForegroundColor Gray
Write-Host "  1. A4 (recomandat)" -ForegroundColor White
Write-Host "  2. Letter" -ForegroundColor White
Write-Host "  3. Custom (introdus manual)" -ForegroundColor White

$pageSizeChoice = Read-Host "Alege (1-3, default: 1)"
switch ($pageSizeChoice) {
    '2' { $pageSize = "letter" }
    '3' {
        $pageSize = Read-Host "Introdu dimensiunea (ex: 4x6in, 10x15cm)"
        if ([string]::IsNullOrWhiteSpace($pageSize)) { $pageSize = $defaultPageSize }
    }
    default { $pageSize = $defaultPageSize }
}

Write-Success "Setări scanare configurate:"
Write-Host "  DPI: $dpi" -ForegroundColor Gray
Write-Host "  Culoare: $bitDepth" -ForegroundColor Gray
Write-Host "  Pagină: $pageSize" -ForegroundColor Gray

# Configurare album
Write-Step "PASUL 3: CONFIGURARE ALBUM"

if ([string]::IsNullOrWhiteSpace($AlbumFolder)) {
    # Detectează albume existente
    $existingAlbums = Get-ChildItem -Path ".." -Directory -Filter "Album*" -ErrorAction SilentlyContinue
    
    if ($existingAlbums.Count -gt 0) {
        Write-Host "Albume existente detectate:" -ForegroundColor Gray
        foreach ($album in $existingAlbums) {
            Write-Host "  - $($album.Name)" -ForegroundColor White
        }
        Write-Host ""
    }
    
    $AlbumFolder = Read-Host "Introdu numărul albumului (ex: Album1, Album2)"
}

if ([string]::IsNullOrWhiteSpace($AlbumName)) {
    $AlbumName = Read-Host "Introdu numele albumului (ex: Familie, Vacanta2020)"
}

# Verifică dacă albumul există deja
$albumPath = Join-Path (Split-Path $PSScriptRoot -Parent) $AlbumFolder
$albumFolder = Join-Path $albumPath $AlbumName
$rawPath = Join-Path $albumFolder "Raw"
$tempPath = Join-Path $albumFolder "Temp"

# Creează directoarele dacă nu există
if (-not (Test-Path $rawPath)) {
    New-Item -ItemType Directory -Path $rawPath -Force | Out-Null
    Write-Success "Creat director Raw: $rawPath"
}
else {
    Write-Info "Director Raw existent: $rawPath"
    
    # Verifică dacă există deja poze scanate
    $existingPhotos = Get-ChildItem -Path $rawPath -Filter "${AlbumName}_p*.png" -ErrorAction SilentlyContinue
    if ($existingPhotos.Count -gt 0) {
        Write-Warning2 "Găsite $($existingPhotos.Count) fotografii existente în Raw"
        
        $lastPhotoNumber = 0
        foreach ($photo in $existingPhotos) {
            if ($photo.Name -match "_p(\d+)\.png$") {
                $num = [int]$matches[1]
                if ($num -gt $lastPhotoNumber) {
                    $lastPhotoNumber = $num
                }
            }
        }
        
        Write-Host "  Ultima fotografie: ${AlbumName}_p$($lastPhotoNumber.ToString('000')).png" -ForegroundColor Gray
        
        $continueChoice = Read-Host "Vrei să continui de la fotografia $($lastPhotoNumber + 1)? (y/n, default: y)"
        if ([string]::IsNullOrWhiteSpace($continueChoice) -or $continueChoice -eq 'y') {
            $StartNumber = $lastPhotoNumber + 1
            Write-Success "Continuare de la fotografia $StartNumber"
        }
    }
}

if (-not (Test-Path $tempPath)) {
    New-Item -ItemType Directory -Path $tempPath -Force | Out-Null
}

Write-Success "Album configurat: $AlbumFolder / $AlbumName"
Write-Host "  Poze salvate în: $rawPath" -ForegroundColor Gray
Write-Host "  Început numerotare: $StartNumber" -ForegroundColor Gray

# Informații despre extragere automată
if ($AutoExtract) {
    Write-Host ""
    Write-Info "Extragere automată ACTIVATĂ"
    Write-Host "  Aria minimă fotografie: $MinPhotoArea px" -ForegroundColor Gray
    Write-Host "  Padding: $Padding px" -ForegroundColor Gray
}

# Scanare în batch
Write-Step "PASUL 4: SCANARE ÎN BATCH"

Write-Host "Pune fotografiile pe scanner (poți pune mai multe simultan)" -ForegroundColor Cyan
Write-Host "Script-ul va:" -ForegroundColor Gray
Write-Host "  1. Scana toată suprafața scanner-ului" -ForegroundColor Gray
Write-Host "  2. Detecta automat fotografiile individuale" -ForegroundColor Gray
Write-Host "  3. Extrage și salva fiecare fotografie separat" -ForegroundColor Gray
Write-Host ""

$batchNumber = 1
$currentPhotoNumber = $StartNumber
$continueScanning = $true
$totalPhotosExtracted = 0

while ($continueScanning) {
    Write-Host ""
    Write-Host "═══ BATCH #$batchNumber ═══" -ForegroundColor Cyan
    Write-Host ""
    
    # Pregătire pentru scanare
    if ($batchNumber -gt 1) {
        Read-Host "Pune următorul set de fotografii pe scanner și apasă ENTER"
    }
    else {
        Read-Host "Apasă ENTER pentru a începe scanarea"
    }
    
    # Scanare batch
    $tempScanFile = Join-Path $tempPath "batch_${batchNumber}_scan.png"
    
    Write-Host ""
    $scanResult = Invoke-ScanPhoto -OutputPath $tempScanFile -Driver $selectedDriver `
        -Device $selectedDevice -Dpi $dpi -BitDepth $bitDepth -PageSize $pageSize
    
    if ($scanResult.Success) {
        Write-Success "Scanare reușită: $($scanResult.SizeMB) MB"
        
        # Compresie opțională
        $compressResult = Invoke-CompressPNG -FilePath $tempScanFile
        if ($compressResult.Success -and $compressResult.CompressionRatio -gt 0) {
            Write-Success "Comprimat: reducere $($compressResult.CompressionRatio)%"
        }
        
        # Extragere automată fotografii
        if ($AutoExtract) {
            Write-Host ""
            $extractResult = Invoke-ExtractPhotos -InputImage $tempScanFile -OutputFolder $rawPath `
                -AlbumName $AlbumName -StartNumber $currentPhotoNumber -MinArea $MinPhotoArea -Padding $Padding
            
            if ($extractResult.Success -and $extractResult.PhotosCount -gt 0) {
                Write-Success "Extrase $($extractResult.PhotosCount) fotografii"
                
                # Afișează pozele extrase
                foreach ($photo in $extractResult.Files) {
                    $size = [math]::Round($photo.Length / 1MB, 2)
                    Write-Host "  ✓ $($photo.Name) ($size MB)" -ForegroundColor Gray
                }
                
                $currentPhotoNumber += $extractResult.PhotosCount
                $totalPhotosExtracted += $extractResult.PhotosCount
            }
            elseif ($extractResult.Success -and $extractResult.PhotosCount -eq 0) {
                Write-Warning2 "Nu s-au detectat fotografii în batch-ul $batchNumber"
                Write-Host "  Încearcă să ajustezi parametrul MinPhotoArea sau verifică pozele pe scanner" -ForegroundColor Yellow
            }
            else {
                Write-ErrorMsg "Eroare la extragere: $($extractResult.Error)"
            }
        }
        else {
            # Fără extragere automată - salvează scanul direct
            $manualScanFile = Join-Path $rawPath "${AlbumName}_batch${batchNumber}.png"
            Move-Item $tempScanFile $manualScanFile -Force
            Write-Success "Scanul salvat: ${AlbumName}_batch${batchNumber}.png"
        }
        
        # Opțiuni pentru continuare
        Write-Host ""
        Write-Host "Ce vrei să faci?" -ForegroundColor Yellow
        Write-Host "  1 - Continuă scanarea (următorul batch) [DEFAULT]" -ForegroundColor White
        Write-Host "  2 - Salvează și oprește" -ForegroundColor White
        Write-Host "  3 - Rescanează batch-ul curent" -ForegroundColor White
        
        do {
            $choice = Read-Host "Alege (1, 2 sau 3, ENTER pentru 1)"
            if ([string]::IsNullOrWhiteSpace($choice)) {
                $choice = '1'
            }
        } while ($choice -notin @('1', '2', '3'))
        
        switch ($choice) {
            '1' {
                $batchNumber++
                continue
            }
            '2' {
                Write-Success "Scanare completă!"
                $continueScanning = $false
            }
            '3' {
                Write-Info "Rescanez batch-ul $batchNumber..."
                
                # Șterge pozele extrase din acest batch dacă există
                if ($AutoExtract -and $extractResult.Success -and $extractResult.PhotosCount -gt 0) {
                    $startDelete = $currentPhotoNumber - $extractResult.PhotosCount
                    for ($i = $startDelete; $i -lt $currentPhotoNumber; $i++) {
                        $photoFile = Join-Path $rawPath "${AlbumName}_p$($i.ToString('000')).png"
                        if (Test-Path $photoFile) {
                            Remove-Item $photoFile -Force
                            Write-Host "  Șters: ${AlbumName}_p$($i.ToString('000')).png" -ForegroundColor Gray
                        }
                    }
                    $currentPhotoNumber = $startDelete
                    $totalPhotosExtracted -= $extractResult.PhotosCount
                }
                
                # Reia scanarea
                continue
            }
        }
    }
    else {
        Write-ErrorMsg "Eșec la scanare: $($scanResult.Error)"
        
        $retry = Read-Host "Încearcă din nou? (y/n, default: y)"
        if ([string]::IsNullOrWhiteSpace($retry) -or $retry -eq 'y') {
            continue
        }
        else {
            $continueScanning = $false
        }
    }
}

# Raport final
Write-Step "RAPORT FINAL"

if ($AutoExtract) {
    $allPhotos = Get-ChildItem -Path $rawPath -Filter "${AlbumName}_p*.png" | Sort-Object Name
    
    Write-Success "Fotografii extrase: $totalPhotosExtracted"
    Write-Host "  Locație: $rawPath" -ForegroundColor Gray
    Write-Host ""
    
    if ($allPhotos.Count -gt 0) {
        Write-Host "Fișiere create:" -ForegroundColor White
        foreach ($photo in $allPhotos) {
            $size = [math]::Round($photo.Length / 1MB, 2)
            Write-Host "  📷 $($photo.Name) ($size MB)" -ForegroundColor Gray
        }
        
        $totalSize = [math]::Round(($allPhotos | Measure-Object Length -Sum).Sum / 1MB, 2)
        Write-Host ""
        Write-Host "Dimensiune totală: $totalSize MB" -ForegroundColor Yellow
    }
}
else {
    $allBatches = Get-ChildItem -Path $rawPath -Filter "${AlbumName}_batch*.png" | Sort-Object Name
    
    Write-Success "Batch-uri scanate: $($allBatches.Count)"
    Write-Host "  Locație: $rawPath" -ForegroundColor Gray
    Write-Host ""
    
    if ($allBatches.Count -gt 0) {
        Write-Host "Fișiere create:" -ForegroundColor White
        foreach ($batch in $allBatches) {
            $size = [math]::Round($batch.Length / 1MB, 2)
            Write-Host "  📄 $($batch.Name) ($size MB)" -ForegroundColor Gray
        }
        
        $totalSize = [math]::Round(($allBatches | Measure-Object Length -Sum).Sum / 1MB, 2)
        Write-Host ""
        Write-Host "Dimensiune totală: $totalSize MB" -ForegroundColor Yellow
    }
}

# Curățare fișiere temporare
if (Test-Path $tempPath) {
    $tempFiles = Get-ChildItem -Path $tempPath -Filter "*.png"
    if ($tempFiles.Count -gt 0) {
        Write-Host ""
        Write-Info "Șterg fișiere temporare..."
        Remove-Item "$tempPath\*.png" -Force -ErrorAction SilentlyContinue
        Write-Success "Fișiere temporare șterse"
    }
}

# Opțiune procesare imagini
Write-Host ""
Write-Host "Dorești să procesezi imaginile acum (eliminare background)?" -ForegroundColor Yellow
Write-Host "  1 - Nu (default)" -ForegroundColor White
Write-Host "  2 - Da, rulează Process-Images.ps1" -ForegroundColor White

$processChoice = Read-Host "Alege (1 sau 2, ENTER pentru 1)"
if ($processChoice -eq '2') {
    Write-Info "Rulez Process-Images.ps1..."
    $processScript = Join-Path $PSScriptRoot "Process-Images.ps1"
    
    if (Test-Path $processScript) {
        $processedPath = Join-Path $albumFolder "Processed"
        & $processScript -InputFolder $rawPath -OutputFolder $processedPath
    }
    else {
        Write-Warning2 "Script-ul Process-Images.ps1 nu a fost găsit"
    }
}

# Salvează setările pentru următoarea utilizare
$envData = @{
    Driver   = $selectedDriver
    Device   = $selectedDevice
    DPI      = $dpi
    BitDepth = $bitDepth
    PageSize = $pageSize
    LastUsed = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
}

try {
    $envData | ConvertTo-Json | Set-Content $envFilePath -Encoding UTF8
    Write-Success "Setări salvate în scan_defaults.env"
}
catch {
    Write-Warning2 "Nu am putut salva setările: $($_.Exception.Message)"
}

Write-Host ""
Write-Header "BATCH SCAN COMPLETAT CU SUCCES! 🎉"
Write-Host "Toate pozele au fost scanate și procesate!" -ForegroundColor Green
Write-Host ""
