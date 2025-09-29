# Samsung M2070 - Script Automatizat de Scanare Album Foto
# PowerShell script pentru scanarea automată cu Samsung M2070

param(
    [Parameter(Mandatory = $true)]
    [string]$AlbumFolder,

    [Parameter(Mandatory = $true)]
    [string]$AlbumName,

    [Parameter(Mandatory = $false)]
    [ValidateSet("Photos", "Documents")]
    [string]$ContentType = "Photos",

    [Parameter(Mandatory = $false)]
    [int]$StartPhoto = 1,

    [Parameter(Mandatory = $false)]
    [int]$EndPhoto = 0,

    [Parameter(Mandatory = $false)]
    [switch]$ProcessImages
)

# Verifică dacă folderul albumului există
if (-not (Test-Path $AlbumFolder)) {
    Write-Error "Folderul $AlbumFolder nu există!"
    exit 1
}

# Creează structura de foldere pentru album
$albumPath = Join-Path $AlbumFolder $AlbumName
$rawScansPath = Join-Path $albumPath "Raw"
$processedPath = Join-Path $albumPath "Processed"
$metadataPath = Join-Path $albumPath "Metadata"

# Creează toate folderele necesare
@($albumPath, $rawScansPath, $processedPath, $metadataPath) | ForEach-Object {
    if (-not (Test-Path $_)) {
        New-Item -ItemType Directory -Path $_ -Force | Out-Null
        Write-Host "Creat folder: $_" -ForegroundColor Green
    }
}

# Setări scanare în funcție de tipul de conținut
switch ($ContentType) {
    "Photos" {
        $resolution = 300
        $colorMode = "Color"
        $format = "PNG"
        $brightness = 0
        $contrast = 0
    }
    "Documents" {
        $resolution = 600
        $colorMode = "Color"
        $format = "PNG"
        $brightness = 0
        $contrast = 5
    }
}

Write-Host "=== CONFIGURARE SCANARE SAMSUNG M2070 ===" -ForegroundColor Cyan
Write-Host "Album: $AlbumName" -ForegroundColor Yellow
Write-Host "Folder: $AlbumFolder" -ForegroundColor Yellow
Write-Host "Tip conținut: $ContentType" -ForegroundColor Yellow
Write-Host "Rezoluție: $resolution DPI" -ForegroundColor Yellow
Write-Host "Mod culoare: $colorMode" -ForegroundColor Yellow
Write-Host "Format: $format" -ForegroundColor Yellow

# Verifică dacă NAPS2 este instalat
$naps2Path = "C:\Program Files\NAPS2\NAPS2.Console.exe"
$samsungScanPath = "C:\Program Files\Samsung\Samsung Printer Software"

if (Test-Path $naps2Path) {
    Write-Host "Folosind NAPS2 pentru scanare..." -ForegroundColor Green
    $useNAPS2 = $true
}
elseif (Test-Path $samsungScanPath) {
    Write-Host "Folosind Samsung Easy Printer Manager..." -ForegroundColor Green
    $useNAPS2 = $false
}
else {
    Write-Error "Nu s-a găsit software de scanare instalat!"
    Write-Host "Instalează NAPS2 de la: https://www.naps2.com/" -ForegroundColor Yellow
    exit 1
}

# Funcție pentru scanare cu NAPS2
function Start-NAPS2Scan {
    param($outputPath, $photoNumber)

    $napsArgs = @(
        "-o", "`"$outputPath`"",
        "--device", "`"Samsung M2070`"",
        "--resolution", $resolution,
        "--format", $format.ToLower()
    )

    if ($colorMode -eq "Grayscale") {
        $napsArgs += "--grayscale"
    }

    Write-Host "Scanez poza $photoNumber..." -ForegroundColor Cyan
    Write-Host "Plasează poza pe scanner și apasă ENTER pentru a continua..." -ForegroundColor Yellow
    Read-Host

    $process = Start-Process -FilePath $naps2Path -ArgumentList $napsArgs -Wait -NoNewWindow -PassThru

    if ($process.ExitCode -eq 0 -and (Test-Path $outputPath)) {
        Write-Host "✓ Poza $photoNumber scanată cu succes!" -ForegroundColor Green
        return $true
    }
    else {
        Write-Warning "Eroare la scanarea pozei $photoNumber"
        return $false
    }
}

# Funcție pentru optimizare imagine (eliminare background)
function Optimize-ScannedImage {
    param($inputPath, $outputPath)

    try {
        # Verifică dacă ImageMagick este instalat
        $magickCmd = Get-Command "magick" -ErrorAction SilentlyContinue
        if (-not $magickCmd) {
            Write-Warning "ImageMagick nu este instalat. Copiez fișierul fără procesare..."
            Copy-Item $inputPath $outputPath
            return $true
        }

        # Procesare cu ImageMagick pentru eliminare background
        $magickArgs = @(
            "`"$inputPath`"",
            "-trim", "+repage",
            "-background", "white",
            "-alpha", "off"
        )

        if ($ContentType -eq "Photos") {
            $magickArgs += @("-enhance", "-normalize")
        }

        $magickArgs += "`"$outputPath`""

        $process = Start-Process -FilePath "magick" -ArgumentList $magickArgs -Wait -NoNewWindow -PassThru

        if ($process.ExitCode -eq 0) {
            Write-Host "  ✓ Imagine procesată: $(Split-Path $outputPath -Leaf)" -ForegroundColor Green
            return $true
        }
        else {
            Write-Warning "Eroare la procesarea imaginii"
            Copy-Item $inputPath $outputPath
            return $false
        }
    }
    catch {
        Write-Warning "Eroare la procesare: $_"
        Copy-Item $inputPath $outputPath
        return $false
    }
}

# Începe procesul de scanare
Write-Host "`n=== ÎNCEPE SCANAREA ===" -ForegroundColor Cyan

$photoNumber = $StartPhoto
$scannedPhotos = @()
$continueScanning = $true

while ($continueScanning) {
    $rawFileName = "$AlbumName" + "_p" + $photoNumber.ToString("000") + ".$($format.ToLower())"
    $rawFilePath = Join-Path $rawScansPath $rawFileName

    if ($useNAPS2) {
        $scanSuccess = Start-NAPS2Scan -outputPath $rawFilePath -photoNumber $photoNumber
    }
    else {
        # Pentru Samsung Easy Printer Manager - implementare manuală
        Write-Host "Scanez poza $photoNumber cu Samsung Easy Printer Manager..." -ForegroundColor Cyan
        Write-Host "Plasează poza pe scanner și apasă ENTER pentru a continua..." -ForegroundColor Yellow
        Read-Host
        Write-Host "Salvează scanul ca: $rawFilePath" -ForegroundColor Yellow
        Write-Host "Apasă ENTER când ai terminat..." -ForegroundColor Yellow
        Read-Host
        $scanSuccess = Test-Path $rawFilePath
    }

    if ($scanSuccess) {
        $scannedPhotos += $rawFilePath

        # Procesează imaginea dacă este cerut
        if ($ProcessImages) {
            $processedFileName = $rawFileName -replace "\.$($format.ToLower())$", "_processed.$($format.ToLower())"
            $processedFilePath = Join-Path $processedPath $processedFileName
            Optimize-ScannedImage -inputPath $rawFilePath -outputPath $processedFilePath
        }

        $photoNumber++

        # Verifică dacă continuă
        if ($EndPhoto -gt 0 -and $photoNumber -gt $EndPhoto) {
            $continueScanning = $false
        }
        else {
            $response = Read-Host "Mai există poze de scanat? (y/n/stop)"
            if ($response -eq "n" -or $response -eq "stop") {
                $continueScanning = $false
            }
        }
    }
    else {
        Write-Warning "Eroare la scanarea pozei $photoNumber. Încerc din nou sau sari? (retry/skip/stop)"
        $response = Read-Host
        switch ($response.ToLower()) {
            "skip" { $photoNumber++; continue }
            "stop" { $continueScanning = $false }
            default { continue } # retry
        }
    }
}

# Generează metadata
$metadata = @{
    "album_name"     = $AlbumName
    "folder"         = $AlbumFolder
    "scan_date"      = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    "scanner_model"  = "Samsung M2070"
    "content_type"   = $ContentType
    "resolution_dpi" = $resolution
    "color_mode"     = $colorMode
    "file_format"    = $format
    "total_photos"   = $scannedPhotos.Count
    "settings"       = @{
        "brightness"     = $brightness
        "contrast"       = $contrast
        "process_images" = $ProcessImages.IsPresent
    }
}

$metadataFile = Join-Path $metadataPath "scan_metadata.json"
$metadata | ConvertTo-Json -Depth 3 | Out-File $metadataFile -Encoding UTF8

Write-Host "`n=== SCANARE COMPLETĂ ===" -ForegroundColor Green
Write-Host "Poze scanate: $($scannedPhotos.Count)" -ForegroundColor Yellow
Write-Host "Locația fișierelor: $albumPath" -ForegroundColor Yellow
Write-Host "Metadata salvată în: $metadataFile" -ForegroundColor Yellow

Write-Host "`n🎉 Proces complet finalizat!" -ForegroundColor Green