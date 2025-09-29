# Script Multi-Scan Albume Foto - MultiScan.ps1
# PowerShell script pentru scanarea mai multor fotografii simultan cu extragere automată

Write-Host "=== MULTI-SCAN ALBUME FOTO - SCANARE ÎN LOT ===" -ForegroundColor Cyan
Write-Host ""

# Încarcă setările default din ENV file
$envFilePath = Join-Path $PSScriptRoot "scan_defaults.env"
$scanDefaults = @{}

if (Test-Path $envFilePath) {
    try {
        $scanDefaults = Get-Content $envFilePath -Raw | ConvertFrom-Json
        Write-Host "Setări încărcate din $envFilePath" -ForegroundColor Gray
    }
    catch {
        Write-Warning "Nu am putut încărca setările din ENV file: $($_.Exception.Message)"
        Write-Host "Voi folosi setările default pentru fotografii color." -ForegroundColor Yellow
    }
}
else {
    Write-Host "Fișierul ENV nu există. Voi folosi setările default pentru fotografii color." -ForegroundColor Yellow
}

# PASUL 1: Alegere driver și scanner
$step = 1
while ($step -le 3) {
    if ($step -eq 1) {
        Write-Host "=== PASUL 1: ALEGERE DRIVER ȘI SCANNER ===" -ForegroundColor Yellow

        # Verifică dacă NAPS2 este disponibil
        $naps2Path = "C:\Program Files\NAPS2\NAPS2.Console.exe"
        if (-not (Test-Path $naps2Path)) {
            Write-Error "NAPS2 nu este instalat la $naps2Path"
            Write-Host "Instalează NAPS2 de la: https://www.naps2.com/" -ForegroundColor Yellow
            exit 1
        }

        # Alegere driver (încarcă default din ENV sau folosește TWAIN)
        $defaultDriver = if ($scanDefaults.Driver) { $scanDefaults.Driver } else { "twain" }
        Write-Host "Drivere disponibile:" -ForegroundColor Gray
        Write-Host "  1. TWAIN (recomandat pentru scanere USB)" -ForegroundColor White
        Write-Host "  2. WIA (Windows Image Acquisition - pentru scanere moderne)" -ForegroundColor White
        Write-Host "  3. eSCL (pentru scanere de REȚEA/LAN - protocol modern)" -ForegroundColor White

        $driverChoice = Read-Host "Alege driver-ul (1-3, default $($defaultDriver -eq 'twain' ? 1 : $defaultDriver -eq 'wia' ? 2 : 3))"
        switch ($driverChoice) {
            '2' { $selectedDriver = "wia" }
            '3' { $selectedDriver = "escl" }
            default { $selectedDriver = $defaultDriver }
        }

        Write-Host "➤ Driver ales: $selectedDriver" -ForegroundColor Green

        # Listează dispozitivele disponibile cu driver-ul ales
        Write-Host "Detectez dispozitivele disponibile..." -ForegroundColor Gray
        $availableDevices = & $naps2Path --driver $selectedDriver --listdevices 2>$null
        $devices = $availableDevices | Where-Object { $_ -and $_.Trim() -ne "" }

        if ($devices.Count -eq 0) {
            Write-Error "Nu s-au găsit dispozitive $selectedDriver disponibile!"
            Write-Host "Verifică că scannerul este conectat și driverul este instalat." -ForegroundColor Yellow
            if ($selectedDriver -eq "twain") {
                Write-Host "Pentru scanere de REȚEA, încearcă driver-ul eSCL (opțiunea 3)." -ForegroundColor Yellow
            }
            elseif ($selectedDriver -eq "escl") {
                Write-Host "Pentru scanere eSCL, asigură-te că scanner-ul este accesibil în rețea." -ForegroundColor Yellow
                Write-Host "Verifică adresa IP a scanner-ului și că firewall-ul permite conexiunea." -ForegroundColor Yellow
            }
            Write-Host "Poți încerca să schimbi driver-ul." -ForegroundColor Yellow
            exit 1
        }

        Write-Host "Dispozitive găsite:" -ForegroundColor Green
        for ($i = 0; $i -lt $devices.Count; $i++) {
            Write-Host "  $($i + 1). $($devices[$i])" -ForegroundColor White
        }

        # Încarcă dispozitivul default din ENV sau cere alegere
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
            $deviceChoice = Read-Host "Alege dispozitivul (1-$($devices.Count))$($defaultDeviceIndex -ge 0 ? ', default: 2' : '')"
            if ([string]::IsNullOrWhiteSpace($deviceChoice) -and $defaultDeviceIndex -ge 0) {
                $deviceIndex = $defaultDeviceIndex
            }
            else {
                $deviceIndex = [int]$deviceChoice - 1
            }
        } while ($deviceIndex -lt 0 -or $deviceIndex -ge $devices.Count)

        $selectedDevice = $devices[$deviceIndex]
        Write-Host "➤ Dispozitiv ales: $selectedDevice" -ForegroundColor Green

        $step = 2
    }
    elseif ($step -eq 2) {
        # PASUL 2: Stabilire mod scanare pentru fotografii
        Write-Host ""
        Write-Host "=== PASUL 2: MOD SCANARE PENTRU FOTOGRAFII ===" -ForegroundColor Yellow

        # Defaults pentru fotografii color
        $defaultDpi = if ($scanDefaults.DPI) { [int]$scanDefaults.DPI } else { 300 }
        $defaultBitDepth = if ($scanDefaults.BitDepth) { $scanDefaults.BitDepth } else { "color" }
        $defaultPageSize = if ($scanDefaults.PageSize) { $scanDefaults.PageSize } else { "a4" }

        Write-Host "Setări default pentru fotografii: $defaultDpi DPI, $defaultBitDepth, $defaultPageSize" -ForegroundColor Gray
        Write-Host ""

        # DPI
        $dpi = Read-Host "Rezoluție DPI (default $defaultDpi pentru fotografii)"
        if ([string]::IsNullOrWhiteSpace($dpi)) { $dpi = $defaultDpi }
        $dpi = [int]$dpi

        # Bit depth - optimizat pentru fotografii
        Write-Host "Opțiuni bit depth pentru fotografii:" -ForegroundColor Gray
        Write-Host "  1. Color (recomandat pentru fotografii)" -ForegroundColor White
        Write-Host "  2. Grayscale (pentru fotografii alb-negru)" -ForegroundColor White

        $bitDepthChoice = Read-Host "Alege bit depth (1-2, default 1)"
        switch ($bitDepthChoice) {
            '2' { $bitDepth = "gray" }
            default { $bitDepth = $defaultBitDepth }
        }

        # Număr fotografii per scanare
        Write-Host "Opțiuni număr fotografii per scanare:" -ForegroundColor Gray
        Write-Host "  1. 1 fotografie (scanare individuală)" -ForegroundColor White
        Write-Host "  2. 2 fotografii (layout orizontal)" -ForegroundColor White
        Write-Host "  3. 4 fotografii (layout 2x2)" -ForegroundColor White

        $photosPerScanChoice = Read-Host "Alege număr fotografii per scanare (1-3, default 1)"
        switch ($photosPerScanChoice) {
            '2' { $photosPerScan = 2 }
            '3' { $photosPerScan = 4 }
            default { $photosPerScan = 1 }
        }

        # Pentru scanare multi-fotografie, forțăm A4 pentru tăiere precisă
        if ($photosPerScan -gt 1) {
            $pageSize = "a4"
            Write-Host "📐 Pentru $photosPerScan fotografii per scanare, forțez dimensiunea A4 pentru tăiere precisă." -ForegroundColor Yellow
        }
        else {
            # Page size - doar pentru scanare individuală
            Write-Host "Opțiuni dimensiune fotografie:" -ForegroundColor Gray
            Write-Host "  1. A4" -ForegroundColor White
            Write-Host "  2. A5" -ForegroundColor White
            Write-Host "  3. Letter" -ForegroundColor White
            Write-Host "  4. Legal" -ForegroundColor White
            Write-Host "  5. $defaultPageSize (din configurație - DEFAULT)" -ForegroundColor Green

            $defaultChoice = "5"  # Întotdeauna default e din configurație
            $pageSizeChoice = Read-Host "Alege dimensiune (1-5, default $defaultChoice)"
            if ([string]::IsNullOrWhiteSpace($pageSizeChoice)) { $pageSizeChoice = $defaultChoice }

            switch ($pageSizeChoice) {
                '1' { $pageSize = "a4" }
                '2' { $pageSize = "a5" }
                '3' { $pageSize = "letter" }
                '4' { $pageSize = "legal" }
                '5' { $pageSize = $defaultPageSize }
                default { $pageSize = $defaultPageSize }
            }
        }

        $step = 3
    }
    elseif ($step -eq 3) {
        # PASUL 3: Afișare configurare și confirmare
        Write-Host ""
        Write-Host "=== PASUL 3: CONFIRMARE CONFIGURARE ===" -ForegroundColor Yellow
        Write-Host "Driver: $selectedDriver" -ForegroundColor White
        Write-Host "Dispozitiv: $selectedDevice" -ForegroundColor White
        Write-Host "Rezoluție: $dpi DPI" -ForegroundColor White
        Write-Host "Culoare: $bitDepth" -ForegroundColor White
        Write-Host "Dimensiune: $pageSize" -ForegroundColor White
        Write-Host "Fotografii per scanare: $photosPerScan" -ForegroundColor White
        Write-Host ""

        $confirm = Read-Host "Confirmă configurația? ENTER pentru da, 1 pentru revenire la dispozitiv, 2 pentru revenire la mod scanare"
        if ([string]::IsNullOrWhiteSpace($confirm)) {
            $confirm = 'confirm'
            break
        }
        elseif ($confirm -eq '1') {
            # Revenire la pasul 1
            Write-Host "Revenire la alegere dispozitiv..." -ForegroundColor Yellow
            $step = 1
            continue
        }
        elseif ($confirm -eq '2') {
            # Revenire la pasul 2
            Write-Host "Revenire la mod scanare..." -ForegroundColor Yellow
            $step = 2
            continue
        }
        else {
            Write-Host "Opțiune invalidă. ENTER pentru confirmare, 1 sau 2 pentru revenire." -ForegroundColor Red
            continue
        }
    }
}

# Continuă cu scanarea

# Întreabă albumul
$albumName = Read-Host "Numele albumului (fără spații, folosește _ )"
if ([string]::IsNullOrWhiteSpace($albumName)) {
    Write-Error "Trebuie să introduci un nume pentru album!"
    exit 1
}

$albumFolder = $albumName

# Verifică dacă folderul albumului există, dacă nu, îl creează
if (-not (Test-Path $albumFolder)) {
    New-Item -ItemType Directory -Path $albumFolder -Force | Out-Null
    Write-Host "Creat folder album: $albumFolder" -ForegroundColor Green
}

# Creează folderul Raw pentru fotografii
$rawPath = Join-Path $albumFolder "Raw"
if (-not (Test-Path $rawPath)) {
    New-Item -ItemType Directory -Path $rawPath -Force | Out-Null
    Write-Host "Creat folder Raw: $rawPath" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== CONFIGURARE SCANARE ALBUM FOTO ===" -ForegroundColor Yellow
Write-Host "Album: $albumName"
Write-Host "Locația: $rawPath"
Write-Host "Dispozitiv: $selectedDevice"
Write-Host "Setări: $dpi DPI, $bitDepth, $pageSize, PNG"
Write-Host "Fotografii per scanare: $photosPerScan"
Write-Host ""

# PASUL 4: Începe procedura de scanare

# Funcție pentru scanarea uneia sau mai multor fotografii
function Invoke-ScanPhoto {
    param (
        [string]$filePath,
        [string]$device,
        [string]$driver,
        [int]$dpi,
        [string]$bitDepth,
        [string]$pageSize,
        [int]$photosPerScan = 1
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
            # Optimizare imagine pentru fotografii
            $originalSize = (Get-Item $filePath).Length
            & magick $filePath -define png:compression-level=9 -define png:compression-filter=5 $filePath
            $optimizedSize = (Get-Item $filePath).Length
            $compressionRatio = [math]::Round(($originalSize - $optimizedSize) / $originalSize * 100, 1)
            $optimizedSizeMB = [math]::Round($optimizedSize / 1MB, 2)

            # Dacă sunt mai multe fotografii per scanare, taie automat
            if ($photosPerScan -gt 1) {
                $splitResults = Split-PhotoLayout -InputFile $filePath -PhotosPerScan $photosPerScan
                return @{
                    Success          = $true
                    SizeMB           = $optimizedSizeMB
                    CompressionRatio = $compressionRatio
                    SplitFiles       = $splitResults
                    PhotosCount      = $photosPerScan
                }
            }
            else {
                return @{
                    Success          = $true
                    SizeMB           = $optimizedSizeMB
                    CompressionRatio = $compressionRatio
                    SplitFiles       = @($filePath)
                    PhotosCount      = 1
                }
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

# Funcție pentru tăierea automată a fotografiilor din layout multi-foto
function Split-PhotoLayout {
    param (
        [string]$InputFile,
        [int]$PhotosPerScan
    )

    $outputFiles = @()
    $inputDir = Split-Path $InputFile -Parent
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($InputFile)

    # Obține dimensiunile imaginii
    $imageInfo = & magick identify $InputFile
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Nu am putut obține informații despre imagine: $InputFile"
        return @($InputFile)
    }

    # Extrage dimensiunile (format: filename PNG 2480x3508 2480x3508+0+0 8-bit sRGB 2.45MB)
    $dimensions = $imageInfo | Select-String -Pattern "(\d+)x(\d+)" | ForEach-Object { $_.Matches[0].Value }
    $width, $height = $dimensions -split "x" | ForEach-Object { [int]$_ }

    Write-Host "  📐 Tăiere automată: ${width}x${height}px în $PhotosPerScan fotografii" -ForegroundColor Cyan

    if ($PhotosPerScan -eq 4) {
        # Layout 2x2 pentru 4 fotografii
        $halfWidth = [math]::Floor($width / 2)
        $halfHeight = [math]::Floor($height / 2)

        $layouts = @(
            @{ Name = "stânga-sus"; X = 0; Y = 0; W = $halfWidth; H = $halfHeight },
            @{ Name = "dreapta-sus"; X = $halfWidth; Y = 0; W = $halfWidth; H = $halfHeight },
            @{ Name = "stânga-jos"; X = 0; Y = $halfHeight; W = $halfWidth; H = $halfHeight },
            @{ Name = "dreapta-jos"; X = $halfWidth; Y = $halfHeight; W = $halfWidth; H = $halfHeight }
        )
    }
    elseif ($PhotosPerScan -eq 2) {
        # Layout orizontal pentru 2 fotografii
        $halfWidth = [math]::Floor($width / 2)

        $layouts = @(
            @{ Name = "stânga"; X = 0; Y = 0; W = $halfWidth; H = $height },
            @{ Name = "dreapta"; X = $halfWidth; Y = 0; W = $halfWidth; H = $height }
        )
    }
    else {
        # Nu tăiem pentru 1 fotografie
        return @($InputFile)
    }

    # Taie fiecare regiune
    for ($i = 0; $i -lt $layouts.Count; $i++) {
        $layout = $layouts[$i]
        $outputFile = Join-Path $inputDir "$baseName`_part$($i + 1).png"

        $cropArgs = @(
            $InputFile,
            "-crop", "$($layout.W)x$($layout.H)+$($layout.X)+$($layout.Y)",
            "+repage",
            "-trim",
            "+repage",
            $outputFile
        )

        & magick $cropArgs
        if ($LASTEXITCODE -eq 0 -and (Test-Path $outputFile)) {
            # Optimizează fiecare bucată
            & magick $outputFile -define png:compression-level=9 -define png:compression-filter=5 $outputFile
            $outputFiles += $outputFile
            Write-Host "    ✓ Extrasă partea $($i + 1): $($layout.Name)" -ForegroundColor Green
        }
        else {
            Write-Warning "Eșec la tăierea părții $($i + 1)"
        }
    }

    # Șterge fișierul original dacă toate părțile au fost extrase cu succes
    if ($outputFiles.Count -eq $PhotosPerScan) {
        Remove-Item $InputFile -Force
        Write-Host "    🗑️  Șters fișierul original (înlocuit cu $PhotosPerScan părți)" -ForegroundColor Gray
    }

    return $outputFiles
}

# Detectează fotografii existente și continuă
$existingFiles = Get-ChildItem -Path $rawPath -Filter "$albumName*.png" -ErrorAction SilentlyContinue | Sort-Object Name
if ($existingFiles.Count -gt 0) {
    $lastFile = $existingFiles | Select-Object -Last 1
    $lastPhotoNumber = [int]($lastFile.BaseName -replace ".*_p(\d+)", '$1')
    $startPhotoNumber = $lastPhotoNumber + 1

    Write-Host ""
    Write-Host "⚠️  GĂSITE $($existingFiles.Count) FOTOGRAFII DEJA SCANATE!" -ForegroundColor Yellow
    Write-Host "Ultima fotografie: $($lastFile.Name) (fotografia $lastPhotoNumber)" -ForegroundColor Gray
    Write-Host "Voi continua cu fotografia $startPhotoNumber" -ForegroundColor Green
    Write-Host ""

    foreach ($file in $existingFiles) {
        $size = [math]::Round($file.Length / 1MB, 2)
        Write-Host "  � $($file.Name) ($size MB)" -ForegroundColor Gray
    }
    Write-Host ""
}
else {
    Write-Host "Nu există fotografii scanate anterior. Încep cu fotografia 1." -ForegroundColor Green
    $startPhotoNumber = 1
}

Read-Host "Apasă ENTER pentru a începe/continua scanarea"

$photoNumber = $startPhotoNumber
$continueScanning = $true

while ($continueScanning) {
    $fileName = "{0}_p{1:D3}.png" -f $albumName, $photoNumber
    $filePath = Join-Path $rawPath $fileName

    if (Test-Path $filePath) {
        Write-Host "� Fotografia $photoNumber există deja: $fileName" -ForegroundColor Yellow
        $photoNumber++
        continue
    }

    Write-Host ""
    if ($photosPerScan -eq 1) {
        Write-Host "=== SCANEZ FOTOGRAFIA $photoNumber ===" -ForegroundColor Cyan
    }
    else {
        Write-Host "=== SCANEZ $photosPerScan FOTOGRAFII ($photoNumber-$($photoNumber + $photosPerScan - 1)) ===" -ForegroundColor Cyan
    }

    $result = Invoke-ScanPhoto -filePath $filePath -device $selectedDevice -driver $selectedDriver -dpi $dpi -bitDepth $bitDepth -pageSize $pageSize -photosPerScan $photosPerScan

    if ($result.Success) {
        if ($photosPerScan -eq 1) {
            Write-Host "✅ Fotografia $photoNumber scanată cu succes!" -ForegroundColor Green
            Write-Host "   Fișier: $fileName ($($result.SizeMB) MB)" -ForegroundColor Gray
        }
        else {
            Write-Host "✅ $photosPerScan fotografii scanate și extrase cu succes!" -ForegroundColor Green
            Write-Host "   Fișier scanare: $fileName ($($result.SizeMB) MB)" -ForegroundColor Gray
            for ($i = 0; $i -lt $result.SplitFiles.Count; $i++) {
                $splitFileName = Split-Path $result.SplitFiles[$i] -Leaf
                Write-Host "   📸 Fotografia $($photoNumber + $i): $splitFileName" -ForegroundColor Green
            }
        }

        if ($result.CompressionRatio -gt 0) {
            Write-Host "   📦 Comprimat: reducere $($result.CompressionRatio)%" -ForegroundColor Green
        }

        # Incrementăm numărul de fotografii procesate
        $photoNumber += $result.PhotosCount

        # Păstrăm ultima fotografie scanată ca referință
        $lastScanned = $photoNumber - 1

        Write-Host ""
        Write-Host "Ce vrei să faci?" -ForegroundColor Yellow
        Write-Host "1 - Continuă scanarea (următoarea fotografie) [DEFAULT]" -ForegroundColor White
        Write-Host "2 - Salvează și oprește" -ForegroundColor White
        Write-Host "3 - Rescanează fotografia anterioară/curentă (dacă are erori)" -ForegroundColor White

        do {
            $choice = Read-Host "Alege (1, 2 sau 3, sau ENTER pentru continuare)"
            if ([string]::IsNullOrWhiteSpace($choice)) {
                $choice = '1'
            }
        } while ($choice -notin @('1', '2', '3'))

        switch ($choice) {
            '1' {
                # Trecem la următorul set de fotografii
                Write-Host ""
                Write-Host "Pune următorul set de fotografii pe scanner..." -ForegroundColor Cyan
                continue
            }
            '2' {
                Write-Host "Scanare completă! Salvez și opresc." -ForegroundColor Green
                break
            }
            '3' {
                # Revenim la fotografia anterioară
                if ($lastScanned - $photosPerScan + 1 -ge 1) {
                    $photoNumber = $lastScanned - $photosPerScan + 1
                    Write-Host "Revenim la fotografia $photoNumber pentru rescanare..." -ForegroundColor Yellow
                }
                else {
                    Write-Host "Nu există fotografii anterioare pentru rescanare." -ForegroundColor Red
                }
                continue
            }
        }
    }
    else {
        Write-Host "❌ Eșec la scanarea fotografiei $photoNumber!" -ForegroundColor Red
        if ($result.Error) {
            Write-Host "   Eroare: $($result.Error)" -ForegroundColor Red
        }

        $retry = Read-Host "Încearcă din nou? (ENTER pentru da, orice altceva pentru a sări)"
        if ([string]::IsNullOrWhiteSpace($retry)) {
            Write-Host "Reîncerc..." -ForegroundColor Yellow
            continue
        }
        else {
            Write-Host "Sar peste fotografia $photoNumber..." -ForegroundColor Yellow
            $photoNumber++
            continue
        }
    }
}

# Raport final
$totalPhotos = $photoNumber - 1
$allFiles = Get-ChildItem $rawPath -Filter "$albumName*.png" | Sort-Object Name

Write-Host ""
Write-Host "=== SCANARE COMPLETĂ ===" -ForegroundColor Green
Write-Host "Fotografii scanate: $totalPhotos" -ForegroundColor Yellow
Write-Host "Locația fișierelor: $rawPath" -ForegroundColor Yellow
Write-Host ""
Write-Host "Fișiere create:" -ForegroundColor White
foreach ($file in $allFiles) {
    $size = [math]::Round($file.Length / 1MB, 2)
    Write-Host "  � $($file.Name) ($size MB)" -ForegroundColor Gray
}

$totalSize = [math]::Round(($allFiles | Measure-Object Length -Sum).Sum / 1MB, 2)
Write-Host ""
Write-Host "Dimensiune totală: $totalSize MB" -ForegroundColor Yellow

# Întrebare despre procesare imagini
Write-Host ""
Write-Host "Dorești să procesezi imaginile acum (eliminare background)?" -ForegroundColor Yellow
Write-Host "1 - Nu (default)" -ForegroundColor White
Write-Host "2 - Da, rulează Process-Images.ps1" -ForegroundColor White

$processImagesChoice = Read-Host "Alege (1 sau 2, ENTER pentru 1)"
if ([string]::IsNullOrWhiteSpace($processImagesChoice)) {
    $processImagesChoice = '1'
}

if ($processImagesChoice -eq '2') {
    Write-Host "Rulez Process-Images.ps1..." -ForegroundColor Cyan
    $processImagesScript = Join-Path $PSScriptRoot "Process-Images.ps1"
    if (Test-Path $processImagesScript) {
        & $processImagesScript -InputFolder $rawPath -OutputFolder (Join-Path $albumFolder "Processed")
    }
    else {
        Write-Warning "Script-ul Process-Images.ps1 nu a fost găsit în $PSScriptRoot"
    }
}

# Salvează setările în ENV file pentru următoarea utilizare
$envFilePath = Join-Path $PSScriptRoot "scan_defaults.env"
$scanDefaults = @{
    Driver   = $selectedDriver
    Device   = $selectedDevice
    DPI      = $dpi
    BitDepth = $bitDepth
    PageSize = $pageSize
    LastUsed = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
}

try {
    $scanDefaults | ConvertTo-Json | Set-Content $envFilePath -Encoding UTF8
    Write-Host "Setări salvate în $envFilePath" -ForegroundColor Gray
}
catch {
    Write-Warning "Nu am putut salva setările în ENV file: $($_.Exception.Message)"
}

Write-Host "Script terminat." -ForegroundColor Green