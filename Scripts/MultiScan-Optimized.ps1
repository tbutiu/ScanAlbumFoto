# Script Multi-Scan Albume Foto - MultiScan-Optimized.ps1
# PowerShell script pentru scanarea mai multor fotografii simultan cu extragere automată
# VERSIUNE OPTIMIZATĂ cu modul comun și performanță îmbunătățită

#Requires -Modules .\ScanUtils.psm1

Write-Host "=== MULTI-SCAN ALBUME FOTO - SCANARE ÎN LOT (OPTIMIZAT) ===" -ForegroundColor Cyan
Write-Host ""

# Import modul comun
Import-Module (Join-Path $PSScriptRoot "ScanUtils.psm1") -Force

# Încarcă setările default
$scanDefaults = Get-ScanDefaults

# Verifică NAPS2
$naps2Path = Get-Naps2Path
if (-not $naps2Path) { exit 1 }

# PASUL 1: Alegere driver și scanner
$step = 1
while ($step -le 3) {
    if ($step -eq 1) {
        Write-Host "=== PASUL 1: ALEGERE DRIVER ȘI SCANNER ===" -ForegroundColor Yellow
        
        # Selectare driver
        $defaultDriver = if ($scanDefaults.Driver) { $scanDefaults.Driver } else { "twain" }
        $selectedDriver = Select-ScanDriver -DefaultDriver $defaultDriver
        
        # Selectare dispozitiv
        $defaultDevice = if ($scanDefaults.Device) { $scanDefaults.Device } else { $null }
        $selectedDevice = Select-ScanDevice -Driver $selectedDriver -Naps2Path $naps2Path -DefaultDevice $defaultDevice
        
        if (-not $selectedDevice) {
            Write-Host "Nu s-a putut selecta un dispozitiv. Ieșire..." -ForegroundColor Red
            exit 1
        }
        
        $step = 2
    }
    elseif ($step -eq 2) {
        # PASUL 2: Stabilire mod scanare pentru fotografii
        Write-Host ""
        Write-Host "=== PASUL 2: MOD SCANARE PENTRU FOTOGRAFII ===" -ForegroundColor Yellow
        
        # Setări de bază
        $settings = Get-ScanSettings -Defaults $scanDefaults -ForPhotos
        $dpi = $settings.DPI
        $bitDepth = $settings.BitDepth
        $pageSize = $settings.PageSize
        
        # Număr fotografii per scanare
        Write-Host "Opțiuni număr fotografii per scanare:" -ForegroundColor Gray
        Write-Host "  1. 1 fotografie (scanare individuală)" -ForegroundColor White
        Write-Host "  2. 2 fotografii (layout orizontal)" -ForegroundColor White
        Write-Host "  3. 4 fotografii (layout 2x2)" -ForegroundColor White
        
        $photosPerScanChoice = Read-Host "Alege număr fotografii per scanare (1-3, default 1)"
        $photosPerScan = switch ($photosPerScanChoice) {
            '2' { 2 }
            '3' { 4 }
            default { 1 }
        }
        
        # Pentru scanare multi-fotografie, forțăm A4
        if ($photosPerScan -gt 1) {
            $pageSize = "a4"
            Write-Host "📐 Pentru $photosPerScan fotografii per scanare, setez dimensiunea A4." -ForegroundColor Yellow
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
        
        $confirm = Read-Host "Confirmă configurația? ENTER pentru da, 1 pentru dispozitiv, 2 pentru setări"
        if ([string]::IsNullOrWhiteSpace($confirm)) {
            break
        }
        elseif ($confirm -eq '1') {
            $step = 1
            continue
        }
        elseif ($confirm -eq '2') {
            $step = 2
            continue
        }
        else {
            Write-Host "Opțiune invalidă. ENTER pentru confirmare, 1 sau 2 pentru revenire." -ForegroundColor Red
            continue
        }
    }
}

# Întreabă albumul
$albumName = Read-Host "Numele albumului (fără spații, folosește _ )"
if ([string]::IsNullOrWhiteSpace($albumName)) {
    Write-Error "Trebuie să introduci un nume pentru album!"
    exit 1
}

$albumFolder = $albumName

# Creează structura de foldere
if (-not (Test-Path $albumFolder)) {
    New-Item -ItemType Directory -Path $albumFolder -Force | Out-Null
    Write-Host "Creat folder album: $albumFolder" -ForegroundColor Green
}

$rawPath = New-AlbumStructure -AlbumPath $albumFolder

Write-Host ""
Write-Host "=== CONFIGURARE SCANARE ALBUM FOTO ===" -ForegroundColor Yellow
Write-Host "Album: $albumName" -ForegroundColor White
Write-Host "Locația: $rawPath" -ForegroundColor White
Write-Host "Dispozitiv: $selectedDevice" -ForegroundColor White
Write-Host "Setări: $dpi DPI, $bitDepth, $pageSize, PNG" -ForegroundColor White
Write-Host "Fotografii per scanare: $photosPerScan" -ForegroundColor White
Write-Host ""

# Funcție pentru scanarea uneia sau mai multor fotografii
function Invoke-ScanPhoto {
    param (
        [string]$FilePath,
        [string]$Device,
        [string]$Driver,
        [int]$Dpi,
        [string]$BitDepth,
        [string]$PageSize,
        [int]$PhotosPerScan = 1
    )
    
    $napsArgs = @(
        "-o", "`"$FilePath`"",
        "--driver", "$Driver",
        "--device", "`"$Device`"",
        "--dpi", "$Dpi",
        "--bitdepth", "$BitDepth",
        "--pagesize", "$PageSize",
        "--force",
        "--verbose"
    )
    
    try {
        $process = Start-Process -FilePath $naps2Path -ArgumentList $napsArgs -Wait -NoNewWindow -PassThru -ErrorAction Stop
        
        if ($process.ExitCode -eq 0 -and (Test-Path $FilePath)) {
            # Optimizare imagine folosind modulul
            $optimization = Optimize-PngImage -FilePath $FilePath
            
            if (-not $optimization) {
                Write-Warning "Optimizarea a eșuat pentru $FilePath"
                return @{ Success = $false }
            }
            
            # Dacă sunt mai multe fotografii per scanare, taie automat
            if ($PhotosPerScan -gt 1) {
                $splitResults = Split-PhotoLayout -InputFile $FilePath -PhotosPerScan $PhotosPerScan
                return @{
                    Success          = $true
                    SizeMB           = $optimization.OptimizedSizeMB
                    CompressionRatio = $optimization.CompressionRatio
                    SplitFiles       = $splitResults
                    PhotosCount      = $PhotosPerScan
                }
            }
            else {
                return @{
                    Success          = $true
                    SizeMB           = $optimization.OptimizedSizeMB
                    CompressionRatio = $optimization.CompressionRatio
                    SplitFiles       = @($FilePath)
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

# Funcție optimizată pentru tăierea automată a fotografiilor
function Split-PhotoLayout {
    param (
        [string]$InputFile,
        [int]$PhotosPerScan
    )
    
    $outputFiles = @()
    $inputDir = Split-Path $InputFile -Parent
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($InputFile)
    
    # Folosește funcția din modul pentru informații imagine
    $imageInfo = Get-ImageInfo -FilePath $InputFile
    
    if (-not $imageInfo) {
        Write-Warning "Nu am putut obține informații despre imagine: $InputFile"
        return @($InputFile)
    }
    
    $width = $imageInfo.Width
    $height = $imageInfo.Height
    
    Write-Host "  📐 Tăiere automată: ${width}x${height}px în $PhotosPerScan fotografii" -ForegroundColor Cyan
    
    # Determină layout-ul
    $layouts = if ($PhotosPerScan -eq 4) {
        # Layout 2x2
        $halfWidth = [math]::Floor($width / 2)
        $halfHeight = [math]::Floor($height / 2)
        
        @(
            @{ Name = "stânga-sus"; X = 0; Y = 0; W = $halfWidth; H = $halfHeight },
            @{ Name = "dreapta-sus"; X = $halfWidth; Y = 0; W = $halfWidth; H = $halfHeight },
            @{ Name = "stânga-jos"; X = 0; Y = $halfHeight; W = $halfWidth; H = $halfHeight },
            @{ Name = "dreapta-jos"; X = $halfWidth; Y = $halfHeight; W = $halfWidth; H = $halfHeight }
        )
    }
    elseif ($PhotosPerScan -eq 2) {
        # Layout orizontal
        $halfWidth = [math]::Floor($width / 2)
        
        @(
            @{ Name = "stânga"; X = 0; Y = 0; W = $halfWidth; H = $height },
            @{ Name = "dreapta"; X = $halfWidth; Y = 0; W = $halfWidth; H = $height }
        )
    }
    else {
        return @($InputFile)
    }
    
    # Procesare paralelă pentru imagini (mai rapid pentru multiple crop-uri)
    $jobs = @()
    
    for ($i = 0; $i -lt $layouts.Count; $i++) {
        $layout = $layouts[$i]
        $outputFile = Join-Path $inputDir "$baseName`_part$($i + 1).png"
        
        # Creează job pentru procesare paralelă
        $scriptBlock = {
            param($InputFile, $OutputFile, $Layout)
            
            $cropArgs = @(
                $InputFile,
                "-crop", "$($Layout.W)x$($Layout.H)+$($Layout.X)+$($Layout.Y)",
                "+repage",
                "-trim",
                "+repage",
                $OutputFile
            )
            
            & magick $cropArgs
            
            if ($LASTEXITCODE -eq 0 -and (Test-Path $OutputFile)) {
                # Optimizează
                & magick $OutputFile -define png:compression-level=9 -define png:compression-filter=5 $OutputFile
                return @{ Success = $true; File = $OutputFile; Index = $Layout.Index }
            }
            
            return @{ Success = $false }
        }
        
        # Adaugă index pentru ordonare
        $layout.Index = $i
        
        # Start job
        $job = Start-Job -ScriptBlock $scriptBlock -ArgumentList $InputFile, $outputFile, $layout
        $jobs += $job
    }
    
    # Așteaptă finalizarea tuturor job-urilor
    $jobs | Wait-Job | Out-Null
    
    # Colectează rezultatele
    foreach ($job in $jobs) {
        $result = Receive-Job -Job $job
        Remove-Job -Job $job
        
        if ($result.Success) {
            $outputFiles += $result.File
            Write-Host "    ✓ Extrasă partea $($result.Index + 1)" -ForegroundColor Green
        }
        else {
            Write-Warning "Eșec la tăierea părții $($result.Index + 1)"
        }
    }
    
    # Șterge fișierul original dacă toate părțile au fost extrase
    if ($outputFiles.Count -eq $PhotosPerScan) {
        Remove-Item $InputFile -Force -ErrorAction SilentlyContinue
        Write-Host "    🗑️  Șters fișierul original (înlocuit cu $PhotosPerScan părți)" -ForegroundColor Gray
    }
    
    return $outputFiles
}

# Detectează fotografii existente folosind modulul
$photoInfo = Get-LastPhotoNumber -FolderPath $rawPath -AlbumName $albumName

if ($photoInfo.Count -gt 0) {
    Write-Host ""
    Write-Host "⚠️  GĂSITE $($photoInfo.Count) FOTOGRAFII DEJA SCANATE!" -ForegroundColor Yellow
    Write-Host "Ultima fotografie: $($photoInfo.LastFile.Name) (fotografia $($photoInfo.LastNumber))" -ForegroundColor Gray
    Write-Host "Voi continua cu fotografia $($photoInfo.NextNumber)" -ForegroundColor Green
    Write-Host ""
    
    foreach ($file in $photoInfo.ExistingFiles) {
        $size = [math]::Round($file.Length / 1MB, 2)
        Write-Host "  ✓ $($file.Name) ($size MB)" -ForegroundColor Gray
    }
    Write-Host ""
}
else {
    Write-Host "Nu există fotografii scanate anterior. Încep cu fotografia 1." -ForegroundColor Green
}

$startPhotoNumber = $photoInfo.NextNumber

Read-Host "Apasă ENTER pentru a începe/continua scanarea"

$photoNumber = $startPhotoNumber
$continueScanning = $true
$scannedCount = 0

while ($continueScanning) {
    $fileName = "{0}_p{1:D3}.png" -f $albumName, $photoNumber
    $filePath = Join-Path $rawPath $fileName
    
    if (Test-Path $filePath) {
        Write-Host "⚠️ Fotografia $photoNumber există deja: $fileName" -ForegroundColor Yellow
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
    
    # Progress bar
    Show-ScanProgress -CurrentPhoto $scannedCount -TotalPhotos 0 -Activity "Scanare fotografii" -Status "Scanez fotografia $photoNumber..."
    
    $result = Invoke-ScanPhoto -FilePath $filePath -Device $selectedDevice -Driver $selectedDriver -Dpi $dpi -BitDepth $bitDepth -PageSize $pageSize -PhotosPerScan $photosPerScan
    
    if ($result.Success) {
        $scannedCount += $result.PhotosCount
        
        if ($photosPerScan -eq 1) {
            Write-Host "✅ Fotografia $photoNumber scanată cu succes!" -ForegroundColor Green
            Write-Host "   Fișier: $fileName ($($result.SizeMB) MB)" -ForegroundColor Gray
        }
        else {
            Write-Host "✅ $photosPerScan fotografii scanate și extrase cu succes!" -ForegroundColor Green
            for ($i = 0; $i -lt $result.SplitFiles.Count; $i++) {
                $splitFileName = Split-Path $result.SplitFiles[$i] -Leaf
                Write-Host "   📸 Fotografia $($photoNumber + $i): $splitFileName" -ForegroundColor Green
            }
        }
        
        if ($result.CompressionRatio -gt 0) {
            Write-Host "   📦 Comprimat: reducere $($result.CompressionRatio)%" -ForegroundColor Green
        }
        
        $photoNumber += $result.PhotosCount
        $lastScanned = $photoNumber - 1
        
        Write-Host ""
        Write-Host "Ce vrei să faci?" -ForegroundColor Yellow
        Write-Host "1 - Continuă scanarea [DEFAULT/ENTER]" -ForegroundColor White
        Write-Host "2 - Salvează și oprește" -ForegroundColor White
        Write-Host "3 - Rescanează fotografia anterioară" -ForegroundColor White
        
        do {
            $choice = Read-Host "Alege (1, 2 sau 3)"
            if ([string]::IsNullOrWhiteSpace($choice)) { $choice = '1' }
        } while ($choice -notin @('1', '2', '3'))
        
        switch ($choice) {
            '1' {
                Write-Host "Pune următorul set de fotografii pe scanner..." -ForegroundColor Cyan
                continue
            }
            '2' {
                Write-Host "Scanare completă! Salvez și opresc." -ForegroundColor Green
                $continueScanning = $false
                break
            }
            '3' {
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
        
        $retry = Read-Host "Încearcă din nou? (ENTER pentru da, altceva pentru a sări)"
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

# Șterge progress bar
Write-Progress -Activity "Scanare fotografii" -Completed

# Raport final
$totalPhotos = $photoNumber - 1
$allFiles = Get-ChildItem $rawPath -Filter "$albumName*.png" | Sort-Object Name

Write-Host ""
Write-Host "=== SCANARE COMPLETĂ ===" -ForegroundColor Green
Write-Host "Fotografii scanate în sesiunea curentă: $scannedCount" -ForegroundColor Yellow
Write-Host "Total fotografii în album: $($allFiles.Count)" -ForegroundColor Yellow
Write-Host "Locația fișierelor: $rawPath" -ForegroundColor Yellow
Write-Host ""

$totalSize = [math]::Round(($allFiles | Measure-Object Length -Sum).Sum / 1MB, 2)
Write-Host "Dimensiune totală: $totalSize MB" -ForegroundColor Yellow

# Întrebare despre procesare imagini
Write-Host ""
Write-Host "Dorești să procesezi imaginile acum (autocrop și optimizare)?" -ForegroundColor Yellow
Write-Host "1 - Nu (default)" -ForegroundColor White
Write-Host "2 - Da, rulează Process-Images.ps1" -ForegroundColor White

$processImagesChoice = Read-Host "Alege (1 sau 2, ENTER pentru 1)"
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

# Salvează setările folosind modulul
$settingsToSave = @{
    Driver   = $selectedDriver
    Device   = $selectedDevice
    DPI      = $dpi
    BitDepth = $bitDepth
    PageSize = $pageSize
    LastUsed = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
}

Save-ScanDefaults -Settings $settingsToSave

Write-Host "Script terminat." -ForegroundColor Green
