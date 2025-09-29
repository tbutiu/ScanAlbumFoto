# Setup și Verificare Sistem pentru Samsung M2070
# PowerShell script pentru configurarea inițială

Write-Host "=== SETUP SISTEM SCANARE SAMSUNG M2070 ===" -ForegroundColor Cyan
Write-Host "Verificarea și configurarea componentelor necesare...`n" -ForegroundColor Yellow

# Verifică priviligii administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")
if (-not $isAdmin) {
    Write-Warning "Pentru instalări software, rulează ca Administrator!"
}

# Funcție pentru verificarea software-ului instalat
function Test-SoftwareInstalled {
    param([string]$Name, [string]$Path)
    
    if (Test-Path $Path) {
        Write-Host "✅ $Name - Instalat" -ForegroundColor Green
        return $true
    }
    else {
        Write-Host "❌ $Name - Nu este instalat" -ForegroundColor Red
        return $false
    }
}

# Verifică componente necesare
Write-Host "=== VERIFICARE SOFTWARE ===" -ForegroundColor Cyan

$components = @{
    "Samsung M2070 Driver" = "C:\Program Files\Samsung\Samsung Printer Software"
    "NAPS2 (Recomandat)"   = "C:\Program Files\NAPS2\NAPS2.Console.exe" 
    "ImageMagick"          = "C:\Program Files\ImageMagick-7.*\magick.exe"
    "Tesseract OCR"        = "C:\Program Files\Tesseract-OCR\tesseract.exe"
    "Ghostscript"          = "C:\Program Files\gs\gs*\bin\gswin64c.exe"
}

$installed = @{}
foreach ($component in $components.GetEnumerator()) {
    if ($component.Value -like "*\*\*") {
        # Pentru paths cu wildcards
        $found = Get-ChildItem -Path ($component.Value -replace "\\\*.*", "") -Recurse -ErrorAction SilentlyContinue | 
        Where-Object { $_.FullName -like $component.Value } | 
        Select-Object -First 1
        $installed[$component.Key] = $null -ne $found
        if ($found) {
            Write-Host "✅ $($component.Key) - Instalat: $($found.FullName)" -ForegroundColor Green
        }
        else {
            Write-Host "❌ $($component.Key) - Nu este instalat" -ForegroundColor Red
        }
    }
    else {
        $installed[$component.Key] = Test-SoftwareInstalled -Name $component.Key -Path $component.Value
    }
}

Write-Host "`n=== VERIFICARE SCANNER ===" -ForegroundColor Cyan

# Verifică dacă Samsung M2070 este conectat
$printers = Get-WmiObject -Class Win32_Printer | Where-Object { $_.Name -like "*M2070*" -or $_.Name -like "*Samsung*" }

if ($printers) {
    Write-Host "✅ Samsung M2070 detectat:" -ForegroundColor Green
    foreach ($printer in $printers) {
        Write-Host "   - $($printer.Name) (Status: $($printer.PrinterStatus))" -ForegroundColor Gray
    }
}
else {
    Write-Host "❌ Samsung M2070 nu a fost detectat" -ForegroundColor Red
    Write-Host "   Verifică conexiunea USB și driver-ul" -ForegroundColor Yellow
}

# Verifică command line tools disponibile
Write-Host "`n=== VERIFICARE COMMAND LINE TOOLS ===" -ForegroundColor Cyan

$commandTools = @("magick", "tesseract", "gs")
foreach ($tool in $commandTools) {
    try {
        $cmd = Get-Command $tool -ErrorAction Stop
        Write-Host "✅ $tool - Disponibil în PATH: $($cmd.Source)" -ForegroundColor Green
    }
    catch {
        Write-Host "❌ $tool - Nu este în PATH" -ForegroundColor Red
    }
}

# Testează ImageMagick
Write-Host "`n=== TEST IMAGEMAGICK ===" -ForegroundColor Cyan
try {
    $magickTest = & magick --version 2>$null
    if ($magickTest) {
        Write-Host "✅ ImageMagick funcționează:" -ForegroundColor Green
        Write-Host "   $($magickTest[0])" -ForegroundColor Gray
    }
}
catch {
    Write-Host "❌ ImageMagick nu funcționează corect" -ForegroundColor Red
}

# Testează Tesseract
Write-Host "`n=== TEST TESSERACT OCR ===" -ForegroundColor Cyan
try {
    $tesseractTest = & tesseract --version 2>$null
    if ($tesseractTest) {
        Write-Host "✅ Tesseract funcționează:" -ForegroundColor Green
        Write-Host "   $($tesseractTest[0])" -ForegroundColor Gray
        
        # Verifică limbile disponibile
        $languages = & tesseract --list-langs 2>$null
        if ($languages -contains "eng" -and $languages -contains "ron") {
            Write-Host "✅ Limbi disponibile: eng, ron" -ForegroundColor Green
        }
        else {
            Write-Host "⚠️  Limbile eng/ron nu sunt toate disponibile" -ForegroundColor Yellow
        }
    }
}
catch {
    Write-Host "❌ Tesseract nu funcționează corect" -ForegroundColor Red
}

# Creează folderele proiectului dacă nu există
Write-Host "`n=== VERIFICARE STRUCTURĂ PROIECT ===" -ForegroundColor Cyan

$projectFolders = @(
    "Album1", "Album2", "Album3", "Album4", "Album5",
    "Tools", "Scripts", "Docs"
)

foreach ($folder in $projectFolders) {
    if (-not (Test-Path $folder)) {
        New-Item -ItemType Directory -Path $folder -Force | Out-Null
        Write-Host "✅ Creat folder: $folder" -ForegroundColor Green
    }
    else {
        Write-Host "✅ Există folder: $folder" -ForegroundColor Green
    }
}

# Raport final
Write-Host "`n=== RAPORT FINAL ===" -ForegroundColor Cyan

$readyToScan = $true
$issues = @()

if (-not $installed["Samsung M2070 Driver"]) {
    $issues += "Samsung M2070 Driver lipsă"
    $readyToScan = $false
}

if (-not $installed["NAPS2 (Recomandat)"] -and -not $installed["Samsung M2070 Driver"]) {
    $issues += "Software de scanare lipsă"
    $readyToScan = $false
}

if (-not $installed["ImageMagick"]) {
    $issues += "ImageMagick lipsă - procesarea imaginilor va fi limitată"
}

if (-not $installed["Tesseract OCR"]) {
    $issues += "Tesseract OCR lipsă - OCR nu va funcționa"
}

if ($readyToScan) {
    Write-Host "🎉 SISTEM GATA PENTRU SCANARE!" -ForegroundColor Green
    Write-Host "`nComenzile disponibile:" -ForegroundColor Yellow
    Write-Host "   .\Scripts\Samsung-M2070-Scan.ps1 -AlbumFolder 'Album1' -AlbumName 'Familie_2020' -ContentType 'Photos'" -ForegroundColor Gray
}
else {
    Write-Host "⚠️  SISTEM NU ESTE COMPLET CONFIGURAT" -ForegroundColor Yellow
    Write-Host "`nProbleme detectate:" -ForegroundColor Red
    foreach ($issue in $issues) {
        Write-Host "   - $issue" -ForegroundColor Red
    }
}

# Link-uri pentru download
Write-Host "`n=== LINK-URI DOWNLOAD ===" -ForegroundColor Cyan
Write-Host "Samsung M2070 Driver:" -ForegroundColor Yellow
Write-Host "   https://www.samsung.com/us/support/owners/product/xpress-m2070-laser-multifunction-printer" -ForegroundColor Blue

Write-Host "NAPS2 (Recomandat pentru scanare):" -ForegroundColor Yellow  
Write-Host "   https://www.naps2.com/download" -ForegroundColor Blue

Write-Host "ImageMagick:" -ForegroundColor Yellow
Write-Host "   https://imagemagick.org/script/download.php#windows" -ForegroundColor Blue

Write-Host "Tesseract OCR:" -ForegroundColor Yellow
Write-Host "   https://github.com/UB-Mannheim/tesseract/wiki" -ForegroundColor Blue

Write-Host "Ghostscript:" -ForegroundColor Yellow
Write-Host "   https://www.ghostscript.com/download/gsdnld.html" -ForegroundColor Blue

Write-Host "`n✨ Setup complet!" -ForegroundColor Green