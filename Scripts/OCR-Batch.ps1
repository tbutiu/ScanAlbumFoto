# OCR Batch Processing Script
# PowerShell script pentru aplicarea OCR pe imagini

param(
    [Parameter(Mandatory = $true)]
    [string]$InputFolder,

    [Parameter(Mandatory = $false)]
    [string]$OutputFolder = "OCR_Output",

    [Parameter(Mandatory = $false)]
    [string]$Language = "eng+ron",

    [Parameter(Mandatory = $false)]
    [int]$PSM = 6
)

# Verifică dacă Tesseract este instalat
$tesseractPath = Get-Command tesseract -ErrorAction SilentlyContinue
if (-not $tesseractPath) {
    Write-Error "Tesseract OCR nu este instalat sau nu este în PATH"
    Write-Host "Descarcă de la: https://github.com/UB-Mannheim/tesseract/wiki" -ForegroundColor Yellow
    exit 1
}

# Verifică dacă folderul de input există
if (-not (Test-Path $InputFolder)) {
    Write-Error "Folderul de input nu există: $InputFolder"
    exit 1
}

# Creează folderul de output dacă nu există
if (-not (Test-Path $OutputFolder)) {
    New-Item -ItemType Directory -Path $OutputFolder -Force
    Write-Host "Creat folder output: $OutputFolder" -ForegroundColor Green
}

# Găsește toate imaginile
$imageFiles = Get-ChildItem -Path $InputFolder -Include "*.png", "*.jpg", "*.jpeg", "*.tiff", "*.bmp" -Recurse

Write-Host "Găsite $($imageFiles.Count) imagini pentru OCR" -ForegroundColor Yellow
Write-Host "Limbă OCR: $Language" -ForegroundColor Cyan
Write-Host "PSM Mode: $PSM" -ForegroundColor Cyan

$successCount = 0
$errorCount = 0

foreach ($file in $imageFiles) {
    $inputPath = $file.FullName
    $outputBasePath = Join-Path $OutputFolder $file.BaseName
    $txtOutputPath = $outputBasePath + ".txt"
    $jsonOutputPath = $outputBasePath + "_metadata.json"

    Write-Host "Procesez OCR: $($file.Name)" -ForegroundColor Cyan

    try {
        # Rulează Tesseract OCR
        $tesseractArgs = @(
            "`"$inputPath`"",
            "`"$outputBasePath`"",
            "-l", $Language,
            "--psm", $PSM
        )

        $process = Start-Process -FilePath "tesseract" -ArgumentList $tesseractArgs -Wait -NoNewWindow -PassThru -RedirectStandardError "ocr_error.tmp"

        if ($process.ExitCode -eq 0 -and (Test-Path $txtOutputPath)) {
            # Citește textul extras
            $extractedText = Get-Content $txtOutputPath -Raw -Encoding UTF8

            # Creează metadata JSON
            $metadata = @{
                "source_file"         = $file.Name
                "source_path"         = $file.FullName
                "processed_date"      = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
                "ocr_language"        = $Language
                "psm_mode"            = $PSM
                "text_length"         = $extractedText.Length
                "word_count"          = ($extractedText -split '\s+' | Where-Object { $_ -ne "" }).Count
                "confidence_estimate" = if ($extractedText.Length -gt 0) { "Good" } else { "Poor" }
            }

            $metadata | ConvertTo-Json -Depth 3 | Out-File $jsonOutputPath -Encoding UTF8

            Write-Host "  ✓ Finalizat: $($file.Name)" -ForegroundColor Green
            Write-Host "    Text extras: $($extractedText.Length) caractere" -ForegroundColor Gray
            Write-Host "    Cuvinte: $($metadata.word_count)" -ForegroundColor Gray

            $successCount++
        }
        else {
            $errorDetails = if (Test-Path "ocr_error.tmp") { Get-Content "ocr_error.tmp" -Raw } else { "Necunoscut" }
            Write-Warning "Eroare OCR pentru: $($file.Name) - $errorDetails"
            $errorCount++
        }

        # Curăță fișierul temporar de eroare
        if (Test-Path "ocr_error.tmp") {
            Remove-Item "ocr_error.tmp" -Force
        }
    }
    catch {
        Write-Error "Eroare la procesarea OCR $($file.Name): $_"
        $errorCount++
    }
}

Write-Host "`nProcesarea OCR completă!" -ForegroundColor Green
Write-Host "Fișiere procesate cu succes: $successCount" -ForegroundColor Green
Write-Host "Erori: $errorCount" -ForegroundColor $(if ($errorCount -gt 0) { "Red" } else { "Green" })
Write-Host "Rezultatele OCR sunt în: $OutputFolder" -ForegroundColor Yellow

# Generează un raport sumar
$reportPath = Join-Path $OutputFolder "OCR_Report.txt"
$reportContent = @"
Raport OCR - $(Get-Date)
========================

Parametri:
- Folder input: $InputFolder
- Folder output: $OutputFolder
- Limbă: $Language
- PSM Mode: $PSM

Rezultate:
- Imagini procesate: $($imageFiles.Count)
- Succese: $successCount
- Erori: $errorCount
- Rata de succes: $([math]::Round(($successCount / $imageFiles.Count) * 100, 1))%

Fișiere procesate:
$($imageFiles | ForEach-Object { "- $($_.Name)" } | Out-String)
"@

$reportContent | Out-File $reportPath -Encoding UTF8
Write-Host "Raport salvat în: $reportPath" -ForegroundColor Cyan