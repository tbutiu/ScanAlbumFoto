# Process-Images.ps1 - Procesare imagini pentru AUTOCROP și optimizare
# PowerShell script pentru procesarea automată a imaginilor scanate
#
# CE FACE:
# - AUTOCROP: Decupează automat zona cu conținut din imagini mari scanate
# - Redimensionare: La maximum 1920x1080 pixeli
# - Optimizare: Compresie PNG la 85% calitate
#
# CE NU FACE:
# - NU elimină background-ul ALB/CENUȘIU al hârtiei scanate
# - NU face transparență sau eliminare background complexă
# - Pentru eliminare background alb: folosește Photoshop/GIMP/Remove.bg

param(
    [Parameter(Mandatory = $true)]
    [string]$InputFolder,

    [Parameter(Mandatory = $false)]
    [string]$OutputFolder,

    [Parameter(Mandatory = $false)]
    [int]$Quality = 100,

    [Parameter(Mandatory = $false)]
    [int]$MaxWidth = 1920,

    [Parameter(Mandatory = $false)]
    [int]$MaxHeight = 1080
)

# Verifică dacă folderul de input există
if (-not (Test-Path $InputFolder)) {
    Write-Error "Folderul de input nu există: $InputFolder"
    exit 1
}

# Calculează automat folderul de output dacă nu este specificat
if (-not $OutputFolder) {
    $inputFolderName = Split-Path $InputFolder -Leaf
    $parentFolder = Split-Path $InputFolder -Parent

    if ($inputFolderName -eq "raw" -or $inputFolderName -eq "Raw") {
        # Dacă folderul input se termină cu "raw", output-ul va fi "processed" în același director părinte
        $OutputFolder = Join-Path $parentFolder "processed"
    }
    else {
        # Altfel, creează folder "Processed" în același director ca input-ul
        $OutputFolder = Join-Path $InputFolder "Processed"
    }
}

# Verifică dacă ImageMagick este instalat
$magickCmd = Get-Command "magick" -ErrorAction SilentlyContinue
if (-not $magickCmd) {
    Write-Error "ImageMagick nu este instalat sau nu este în PATH"
    Write-Host "Descarcă de la: https://imagemagick.org/script/download.php#windows" -ForegroundColor Yellow
    exit 1
}

# Creează folderul de output dacă nu există
if (-not (Test-Path $OutputFolder)) {
    New-Item -ItemType Directory -Path $OutputFolder -Force
    Write-Host "Creat folder output: $OutputFolder" -ForegroundColor Green
}

# Găsește toate imaginile
$imageFiles = Get-ChildItem -Path $InputFolder -Include "*.png", "*.jpg", "*.jpeg", "*.tiff" -Recurse

Write-Host "Găsite $($imageFiles.Count) imagini pentru procesare" -ForegroundColor Yellow
Write-Host "Eliminare background și optimizare..." -ForegroundColor Cyan

$successCount = 0
$errorCount = 0
$totalSaved = 0

foreach ($file in $imageFiles) {
    $inputPath = $file.FullName
    $fileName = [System.IO.Path]::GetFileNameWithoutExtension($file.Name) + "_processed.png"
    $outputPath = Join-Path $OutputFolder $fileName

    Write-Host "Procesez: $($file.Name)" -ForegroundColor Cyan

    try {
        # Obține dimensiunea originală
        $originalSize = (Get-Item $inputPath).Length

        # Procesează imaginea cu ImageMagick
        # AUTOCROP: Decupează automat zona cu conținut din imaginea mare scanată
        # -fuzz 20%: toleranță pentru variații de culoare la margini
        # -transparent white: face zonele albe transparente (limitat)
        # -trim: elimină marginile goale/transparente
        # +repage: resetează geometria
        # -background white -alpha off: elimină transparența
        # -resize: redimensionează dacă e prea mare
        # -quality: optimizează calitate
        #
        # NOTĂ: Nu elimină background-ul alb al hârtiei scanate!
        # Pentru asta folosește software specializat (Photoshop, Remove.bg)
        $magickArgs = @(
            "`"$inputPath`"",
            "-fuzz", "20%",
            "-transparent", "white",
            "-trim",
            "+repage",
            "-background", "white",
            "-alpha", "off",
            "-resize", "${MaxWidth}x${MaxHeight}>",
            "-quality", $Quality,
            "`"$outputPath`""
        )

        $process = Start-Process -FilePath "magick" -ArgumentList $magickArgs -Wait -NoNewWindow -PassThru

        if ($process.ExitCode -eq 0 -and (Test-Path $outputPath)) {
            $processedSize = (Get-Item $outputPath).Length
            $saved = $originalSize - $processedSize
            $savedMB = [math]::Round($saved / 1MB, 2)
            $processedSizeMB = [math]::Round($processedSize / 1MB, 2)

            Write-Host "  ✓ Finalizat: $($file.Name)" -ForegroundColor Green
            Write-Host "    Dimensiune originală: $([math]::Round($originalSize / 1MB, 2)) MB" -ForegroundColor Gray
            Write-Host "    Dimensiune procesată: $processedSizeMB MB" -ForegroundColor Gray
            Write-Host "    Spațiu economisit: $savedMB MB" -ForegroundColor Green

            $successCount++
            $totalSaved += $saved
        }
        else {
            Write-Warning "Eroare la procesarea: $($file.Name)"
            $errorCount++
        }
    }
    catch {
        Write-Error "Eroare la procesarea $($file.Name): $_"
        $errorCount++
    }
}

$totalSavedMB = [math]::Round($totalSaved / 1MB, 2)

Write-Host "`nProcesarea completă!" -ForegroundColor Green
Write-Host "Imagini procesate cu succes: $successCount" -ForegroundColor Green
Write-Host "Erori: $errorCount" -ForegroundColor $(if ($errorCount -gt 0) { "Red" } else { "Green" })
Write-Host "Spațiu total economisit: $totalSavedMB MB" -ForegroundColor Yellow
Write-Host "Imaginile procesate sunt în: $OutputFolder" -ForegroundColor Yellow

# Generează un raport sumar
$reportPath = Join-Path $OutputFolder "Processing_Report.txt"
$reportContent = @"
Raport Procesare Imagini - $(Get-Date)
=====================================

Parametri:
- Folder input: $InputFolder
- Folder output: $OutputFolder
- Calitate: $Quality%
- Dimensiune maximă: ${MaxWidth}x${MaxHeight}

Rezultate:
- Imagini procesate: $($imageFiles.Count)
- Succese: $successCount
- Erori: $errorCount
- Spațiu economisit: $totalSavedMB MB

Procesare aplicată:
- Eliminare background gol
- Optimizare dimensiune
- Compresie PNG optimizată

Imagini procesate:
$($imageFiles | ForEach-Object { "- $($_.Name)" } | Out-String)
"@

$reportContent | Out-File $reportPath -Encoding UTF8
Write-Host "Raport salvat în: $reportPath" -ForegroundColor Cyan