# Batch PDF Processing Script
# PowerShell script pentru procesarea automată a PDF-urilor

param(
    [Parameter(Mandatory = $true)]
    [string]$InputFolder,

    [Parameter(Mandatory = $false)]
    [string]$OutputFolder = "Processed",

    [Parameter(Mandatory = $false)]
    [int]$Quality = 100,

    [Parameter(Mandatory = $false)]
    [int]$DPI = 300
)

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

# Găsește toate fișierele PDF din folderul de input
$pdfFiles = Get-ChildItem -Path $InputFolder -Filter "*.pdf" -Recurse

Write-Host "Găsite $($pdfFiles.Count) fișiere PDF pentru procesare" -ForegroundColor Yellow

foreach ($file in $pdfFiles) {
    $inputPath = $file.FullName
    $outputPath = Join-Path $OutputFolder ($file.BaseName + "_processed.pdf")

    Write-Host "Procesez: $($file.Name)" -ForegroundColor Cyan

    try {
        # Folosește Ghostscript pentru optimizarea PDF-ului
        $gsCommand = "gs -sDEVICE=pdfwrite -dCompatibilityLevel=1.4 -dPDFSETTINGS=/ebook -dNOPAUSE -dQUIET -dBATCH -dColorImageResolution=$DPI -dGrayImageResolution=$DPI -dMonoImageResolution=$DPI -sOutputFile=`"$outputPath`" `"$inputPath`""

        $process = Start-Process -FilePath "gs" -ArgumentList $gsCommand.Split(' ', [StringSplitOptions]::RemoveEmptyEntries) -Wait -NoNewWindow -PassThru

        if ($process.ExitCode -eq 0) {
            $originalSize = (Get-Item $inputPath).Length / 1MB
            $processedSize = (Get-Item $outputPath).Length / 1MB
            $reduction = [math]::Round((1 - ($processedSize / $originalSize)) * 100, 1)

            Write-Host "  ✓ Finalizat: $($file.Name)" -ForegroundColor Green
            Write-Host "    Dimensiune originală: $([math]::Round($originalSize, 2)) MB" -ForegroundColor Gray
            Write-Host "    Dimensiune procesată: $([math]::Round($processedSize, 2)) MB" -ForegroundColor Gray
            Write-Host "    Reducere: $reduction%" -ForegroundColor Green
        }
        else {
            Write-Warning "Eroare la procesarea: $($file.Name)"
        }
    }
    catch {
        Write-Error "Eroare la procesarea $($file.Name): $_"
    }
}

Write-Host "`nProcesarea completă!" -ForegroundColor Green
Write-Host "Fișierele procesate sunt în: $OutputFolder" -ForegroundColor Yellow