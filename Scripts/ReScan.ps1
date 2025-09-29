# Script ReScan - Rescanează o poză specifică
# PowerShell script pentru rescannarea unei poze dintr-un album existent

param(
    [string]$Scanner,
    [string]$ColorMode,
    [int]$DPI,
    [string]$PageSize
)

Write-Host "=== RESCANARE POZĂ ===" -ForegroundColor Cyan
Write-Host ""

# Calea către fișierul ENV
$envFilePath = Join-Path $PSScriptRoot "scan_defaults.env"

# Funcție pentru încărcarea setărilor din ENV
function Get-ScanDefaults {
    if (Test-Path $envFilePath) {
        try {
            $defaults = Get-Content $envFilePath -Raw | ConvertFrom-Json
            return $defaults
        }
        catch {
            Write-Warning "Fișierul ENV este corupt. Folosesc valori default."
        }
    }
    return $null
}

# Încarcă setările default din ENV
$defaults = Get-ScanDefaults

# Setează parametrii cu defaults din ENV sau valori standard
$selectedDriver = if ($Scanner) { $Scanner } elseif ($defaults -and $defaults.Driver) { $defaults.Driver } else { "twain" }
$selectedDevice = if ($defaults -and $defaults.Device) { $defaults.Device } else { $null }
$bitDepth = if ($ColorMode) { $ColorMode } elseif ($defaults -and $defaults.BitDepth) { $defaults.BitDepth } else { "color" }
$dpi = if ($DPI) { $DPI } elseif ($defaults -and $defaults.DPI) { $defaults.DPI } else { 300 }
$pageSize = if ($PageSize) { $PageSize } elseif ($defaults -and $defaults.PageSize) { $defaults.PageSize } else { "a4" }

# Verifică dacă NAPS2 este disponibil
$naps2Path = "C:\Program Files\NAPS2\NAPS2.Console.exe"
if (-not (Test-Path $naps2Path)) {
    Write-Error "NAPS2 nu este instalat la $naps2Path"
    Write-Host "Instalează NAPS2 de la: https://www.naps2.com/" -ForegroundColor Yellow
    exit 1
}

# Întreabă albumul
$albumName = Read-Host "Numele albumului (fără spații, folosește _ )"
if ([string]::IsNullOrWhiteSpace($albumName)) {
    Write-Error "Trebuie să introduci un nume pentru album!"
    exit 1
}

$albumFolder = "Album$albumName"

# Verifică dacă folderul albumului există
if (-not (Test-Path $albumFolder)) {
    Write-Error "Folderul $albumFolder nu există!"
    exit 1
}

# Detectează albume existente în folderul albumului
$existingAlbums = Get-ChildItem -Path $albumFolder -Directory -ErrorAction SilentlyContinue |
Where-Object { Test-Path (Join-Path $_.FullName "Raw") } |
Select-Object -First 10  # Maximum 10 albume

if ($existingAlbums.Count -eq 0) {
    Write-Error "Nu există albume scanate în $albumFolder!"
    exit 1
}

Write-Host ""
Write-Host "=== ALEGERE ALBUM ===" -ForegroundColor Yellow

if ($existingAlbums.Count -eq 1) {
    # Un singur album existent
    $albumName = $existingAlbums[0].Name
    Write-Host "Găsit album: $albumName" -ForegroundColor Green
}
else {
    # Multiple albume existente
    Write-Host "Găsite $($existingAlbums.Count) albume existente:" -ForegroundColor Green
    for ($i = 0; $i -lt $existingAlbums.Count; $i++) {
        Write-Host "  $($i + 1). $($existingAlbums[$i].Name)" -ForegroundColor White
    }
    Write-Host ""

    do {
        $choice = Read-Host "Alege albumul (1-$($existingAlbums.Count))"
        $choiceNum = [int]$choice - 1
    } while ($choiceNum -lt 0 -or $choiceNum -ge $existingAlbums.Count)

    $albumName = $existingAlbums[$choiceNum].Name
    Write-Host "➤ Ales: $albumName" -ForegroundColor Green
}

# Setează căile
$albumPath = Join-Path $albumFolder $albumName
$rawPath = Join-Path $albumPath "Raw"

# Listează pozele existente
$existingPhotos = Get-ChildItem -Path $rawPath -Filter "$albumName*.png" -ErrorAction SilentlyContinue |
Sort-Object Name |
Where-Object {
    $photoNum = [int]($_.BaseName -replace ".*_p(\d+)", '$1')
    $photoNum -ge 1  # Filtrează doar pozele cu număr >= 1
}

if ($existingPhotos.Count -eq 0) {
    Write-Error "Nu există poze scanate în $rawPath!"
    exit 1
}

Write-Host ""
Write-Host "=== POZE EXISTENTE ===" -ForegroundColor Yellow
Write-Host "Găsite $($existingPhotos.Count) poze:" -ForegroundColor Green

for ($i = 0; $i -lt $existingPhotos.Count; $i++) {
    $photoNum = [int]($existingPhotos[$i].BaseName -replace ".*_p(\d+)", '$1')
    $size = [math]::Round($existingPhotos[$i].Length / 1MB, 2)
    Write-Host ("  {0,2}. Poza {1,3} - {2} ({3} MB)" -f ($i + 1), $photoNum, $existingPhotos[$i].Name, $size) -ForegroundColor White
}

Write-Host ""

# Alege poza de rescannat
do {
    $photoChoice = Read-Host "Alege poza de rescannat (1-$($existingPhotos.Count))"
    $photoIndex = [int]$photoChoice - 1
} while ($photoIndex -lt 0 -or $photoIndex -ge $existingPhotos.Count)

$selectedPhoto = $existingPhotos[$photoIndex]
$photoNumber = [int]($selectedPhoto.BaseName -replace ".*_p(\d+)", '$1')

Write-Host "➤ Vei rescanna: Poza $photoNumber - $($selectedPhoto.Name)" -ForegroundColor Green

# Confirmare setări
Write-Host ""
Write-Host "=== SETĂRI SCANARE ===" -ForegroundColor Yellow
Write-Host "Driver: $selectedDriver" -ForegroundColor White
Write-Host "Culoare: $bitDepth" -ForegroundColor White
Write-Host "Rezoluție: $dpi DPI" -ForegroundColor White
Write-Host "Dimensiune: $pageSize" -ForegroundColor White
Write-Host ""

$confirm = Read-Host "Confirmă setările? ENTER pentru da, orice altceva pentru a anula"
if ($confirm -ne "") {
    Write-Host "Operațiune anulată." -ForegroundColor Yellow
    exit 0
}

# Listează dispozitivele disponibile cu driver-ul ales
Write-Host "Detectez dispozitivele disponibile..." -ForegroundColor Gray
$availableDevices = & $naps2Path --driver $selectedDriver --listdevices 2>$null
$devices = $availableDevices | Where-Object { $_ -and $_.Trim() -ne "" }

if ($devices.Count -eq 0) {
    Write-Error "Nu s-au găsit dispozitive $selectedDriver disponibile!"
    exit 1
}

# Dacă dispozitivul este deja setat din ENV și există în listă, îl folosim
if ($selectedDevice -and ($selectedDevice -in $devices)) {
    Write-Host "Dispozitiv din ENV găsit: $selectedDevice" -ForegroundColor Green
}
elseif ($devices.Count -eq 1) {
    $selectedDevice = $devices[0]
    Write-Host "Dispozitiv găsit: $selectedDevice" -ForegroundColor Green
}
else {
    Write-Host "Dispozitive disponibile:" -ForegroundColor Green
    for ($i = 0; $i -lt $devices.Count; $i++) {
        Write-Host "  $($i + 1). $($devices[$i])" -ForegroundColor White
    }

    do {
        $deviceChoice = Read-Host "Alege dispozitivul (1-$($devices.Count))"
        $deviceIndex = [int]$deviceChoice - 1
    } while ($deviceIndex -lt 0 -or $deviceIndex -ge $devices.Count)

    $selectedDevice = $devices[$deviceIndex]
}

Write-Host "➤ Dispozitiv ales: $selectedDevice" -ForegroundColor Green

# Creează backup al pozei originale
$backupPath = $selectedPhoto.FullName -replace '\.png$', '_backup.png'
Copy-Item $selectedPhoto.FullName $backupPath -Force
Write-Host "Backup creat: $($selectedPhoto.Name) → $(Split-Path $backupPath -Leaf)" -ForegroundColor Gray

# Funcție pentru scanarea unei poze
function Invoke-ScanPhoto {
    param (
        [string]$filePath,
        [string]$device,
        [string]$driver,
        [int]$dpi,
        [string]$bitDepth,
        [string]$pageSize
    )

    $napsArgs = @(
        "-o", "`"$filePath`"",
        "--driver", "$driver",
        "--device", "`"$device`"",
        "--dpi", "$dpi",
        "--bitdepth", "$bitDepth",
        "--pagesize", "$pageSize",
        "--force",
        "--verbose"
    )

    try {
        $process = Start-Process -FilePath $naps2Path -ArgumentList $napsArgs -Wait -NoNewWindow -PassThru -ErrorAction Stop

        if ($process.ExitCode -eq 0 -and (Test-Path $filePath)) {
            # Optimizare imagine
            $originalSize = (Get-Item $filePath).Length
            & magick $filePath -define png:compression-level=9 -define png:compression-filter=5 $filePath
            $optimizedSize = (Get-Item $filePath).Length
            $compressionRatio = [math]::Round(($originalSize - $optimizedSize) / $originalSize * 100, 1)
            $optimizedSizeMB = [math]::Round($optimizedSize / 1MB, 2)

            return @{
                Success          = $true
                SizeMB           = $optimizedSizeMB
                CompressionRatio = $compressionRatio
            }
        }
        else {
            return @{ Success = $false }
        }
    }
    catch {
        return @{ Success = $false; Error = $_.Exception.Message }
    }
}

# Scanează poza nouă
Write-Host ""
Write-Host "=== RESCANARE POZA $photoNumber ===" -ForegroundColor Cyan
Write-Host "Înlocuiesc: $($selectedPhoto.Name)" -ForegroundColor Yellow

$result = Invoke-ScanPhoto -filePath $selectedPhoto.FullName -device $selectedDevice -driver $selectedDriver -dpi $dpi -bitDepth $bitDepth -pageSize $pageSize

if ($result.Success) {
    Write-Host "✅ Poza $photoNumber rescannată cu succes!" -ForegroundColor Green
    Write-Host "   Fișier: $($selectedPhoto.Name) ($($result.SizeMB) MB)" -ForegroundColor Gray
    if ($result.CompressionRatio -gt 0) {
        Write-Host "   📦 Comprimat: reducere $($result.CompressionRatio)%" -ForegroundColor Green
    }

    # Șterge backup-ul dacă scanarea a reușit
    Remove-Item $backupPath -Force
    Write-Host "   🗑️  Backup șters (scanare reușită)" -ForegroundColor Gray
}
else {
    Write-Warning "Eroare la rescannarea pozei $photoNumber!"

    # Restaurează backup-ul în caz de eroare
    Move-Item $backupPath $selectedPhoto.FullName -Force
    Write-Host "   🔄 Backup restaurat" -ForegroundColor Yellow

    if ($result.Error) {
        Write-Host "Eroare: $($result.Error)" -ForegroundColor Red
    }
    exit 1
}

Write-Host ""
Write-Host "=== RESCANARE COMPLETĂ ===" -ForegroundColor Green
Write-Host "Album: $albumName" -ForegroundColor Yellow
Write-Host "Poză: $photoNumber" -ForegroundColor Yellow
Write-Host "Locație: $rawPath" -ForegroundColor Yellow