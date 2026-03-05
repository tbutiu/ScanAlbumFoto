# ScanUtils.psm1 - Modul comun pentru script-urile de scanare
# Funcții reutilizabile pentru toate script-urile de scanare

# Încarcă setările default din ENV file
function Get-ScanDefaults {
    param (
        [string]$EnvFilePath = (Join-Path $PSScriptRoot "scan_defaults.env")
    )
    
    $defaults = @{}
    
    if (Test-Path $EnvFilePath) {
        try {
            $defaults = Get-Content $EnvFilePath -Raw | ConvertFrom-Json
            Write-Host "✓ Setări încărcate din $EnvFilePath" -ForegroundColor Gray
        }
        catch {
            Write-Warning "Nu am putut încărca setările din ENV file: $($_.Exception.Message)"
            Write-Host "Voi folosi setările default pentru fotografii color." -ForegroundColor Yellow
        }
    }
    else {
        Write-Host "Fișierul ENV nu există. Voi folosi setările default pentru fotografii color." -ForegroundColor Yellow
    }
    
    return $defaults
}

# Salvează setările în ENV file
function Save-ScanDefaults {
    param (
        [hashtable]$Settings,
        [string]$EnvFilePath = (Join-Path $PSScriptRoot "scan_defaults.env")
    )
    
    try {
        $Settings | ConvertTo-Json | Set-Content $EnvFilePath -Encoding UTF8
        Write-Host "✓ Setări salvate în $EnvFilePath" -ForegroundColor Gray
        return $true
    }
    catch {
        Write-Warning "Nu am putut salva setările în ENV file: $($_.Exception.Message)"
        return $false
    }
}

# Verifică și returnează calea NAPS2
function Get-Naps2Path {
    $naps2Path = "C:\Program Files\NAPS2\NAPS2.Console.exe"
    
    if (-not (Test-Path $naps2Path)) {
        Write-Error "NAPS2 nu este instalat la $naps2Path"
        Write-Host "Instalează NAPS2 de la: https://www.naps2.com/" -ForegroundColor Yellow
        return $null
    }
    
    return $naps2Path
}

# Selectează driver-ul de scanare
function Select-ScanDriver {
    param (
        [string]$DefaultDriver = "twain"
    )
    
    Write-Host "=== ALEGERE DRIVER SCANARE ===" -ForegroundColor Yellow
    Write-Host "Drivere disponibile:" -ForegroundColor Gray
    Write-Host "  1. TWAIN (recomandat pentru scanere USB)" -ForegroundColor White
    Write-Host "  2. WIA (Windows Image Acquisition - pentru scanere moderne)" -ForegroundColor White
    Write-Host "  3. eSCL (pentru scanere de REȚEA/LAN - protocol modern)" -ForegroundColor White
    
    $defaultChoice = switch ($DefaultDriver) {
        'wia' { 2 }
        'escl' { 3 }
        default { 1 }
    }
    
    $driverChoice = Read-Host "Alege driver-ul (1-3, default $defaultChoice)"
    
    $selectedDriver = switch ($driverChoice) {
        '2' { "wia" }
        '3' { "escl" }
        default { $DefaultDriver }
    }
    
    Write-Host "➤ Driver ales: $selectedDriver" -ForegroundColor Green
    return $selectedDriver
}

# Selectează dispozitivul de scanare
function Select-ScanDevice {
    param (
        [string]$Driver,
        [string]$Naps2Path,
        [string]$DefaultDevice = $null
    )
    
    Write-Host "Detectez dispozitivele disponibile..." -ForegroundColor Gray
    
    $availableDevices = & $Naps2Path --driver $Driver --listdevices 2>$null
    $devices = $availableDevices | Where-Object { $_ -and $_.Trim() -ne "" }
    
    if ($devices.Count -eq 0) {
        Write-Error "Nu s-au găsit dispozitive $Driver disponibile!"
        Write-Host "Verifică că scannerul este conectat și driverul este instalat." -ForegroundColor Yellow
        
        if ($Driver -eq "twain") {
            Write-Host "Pentru scanere de REȚEA, încearcă driver-ul eSCL (opțiunea 3)." -ForegroundColor Yellow
        }
        elseif ($Driver -eq "escl") {
            Write-Host "Pentru scanere eSCL, asigură-te că scanner-ul este accesibil în rețea." -ForegroundColor Yellow
            Write-Host "Verifică adresa IP a scanner-ului și că firewall-ul permite conexiunea." -ForegroundColor Yellow
        }
        
        return $null
    }
    
    Write-Host "Dispozitive găsite:" -ForegroundColor Green
    for ($i = 0; $i -lt $devices.Count; $i++) {
        $marker = if ($devices[$i] -eq $DefaultDevice) { " (default)" } else { "" }
        Write-Host "  $($i + 1). $($devices[$i])$marker" -ForegroundColor White
    }
    
    # Găsește index-ul dispozitivului default
    $defaultDeviceIndex = -1
    if ($DefaultDevice) {
        for ($i = 0; $i -lt $devices.Count; $i++) {
            if ($devices[$i] -eq $DefaultDevice) {
                $defaultDeviceIndex = $i
                break
            }
        }
    }
    
    do {
        $prompt = "Alege dispozitivul (1-$($devices.Count))"
        if ($defaultDeviceIndex -ge 0) {
            $prompt += ", default: $($defaultDeviceIndex + 1)"
        }
        
        $deviceChoice = Read-Host $prompt
        
        if ([string]::IsNullOrWhiteSpace($deviceChoice) -and $defaultDeviceIndex -ge 0) {
            $deviceIndex = $defaultDeviceIndex
        }
        else {
            $deviceIndex = [int]$deviceChoice - 1
        }
    } while ($deviceIndex -lt 0 -or $deviceIndex -ge $devices.Count)
    
    $selectedDevice = $devices[$deviceIndex]
    Write-Host "➤ Dispozitiv ales: $selectedDevice" -ForegroundColor Green
    
    return $selectedDevice
}

# Configurare setări scanare
function Get-ScanSettings {
    param (
        [hashtable]$Defaults = @{},
        [switch]$ForPhotos
    )
    
    Write-Host "=== CONFIGURARE SETĂRI SCANARE ===" -ForegroundColor Yellow
    
    # DPI
    $defaultDpi = if ($Defaults.DPI) { [int]$Defaults.DPI } else { 300 }
    $dpi = Read-Host "Rezoluție DPI (default $defaultDpi pentru fotografii)"
    if ([string]::IsNullOrWhiteSpace($dpi)) { $dpi = $defaultDpi }
    $dpi = [int]$dpi
    
    # Bit depth
    $defaultBitDepth = if ($Defaults.BitDepth) { $Defaults.BitDepth } else { "color" }
    Write-Host "Opțiuni bit depth:" -ForegroundColor Gray
    Write-Host "  1. Color (recomandat pentru fotografii)" -ForegroundColor White
    Write-Host "  2. Grayscale (pentru fotografii alb-negru)" -ForegroundColor White
    
    $bitDepthChoice = Read-Host "Alege bit depth (1-2, default 1)"
    $bitDepth = switch ($bitDepthChoice) {
        '2' { "gray" }
        default { $defaultBitDepth }
    }
    
    # Page size
    $defaultPageSize = if ($Defaults.PageSize) { $Defaults.PageSize } else { "a4" }
    Write-Host "Opțiuni dimensiune:" -ForegroundColor Gray
    Write-Host "  1. A4" -ForegroundColor White
    Write-Host "  2. A5" -ForegroundColor White
    Write-Host "  3. Letter" -ForegroundColor White
    Write-Host "  4. Legal" -ForegroundColor White
    Write-Host "  5. $defaultPageSize (din configurație - DEFAULT)" -ForegroundColor Green
    
    $pageSizeChoice = Read-Host "Alege dimensiune (1-5, default 5)"
    $pageSize = switch ($pageSizeChoice) {
        '1' { "a4" }
        '2' { "a5" }
        '3' { "letter" }
        '4' { "legal" }
        default { $defaultPageSize }
    }
    
    return @{
        DPI      = $dpi
        BitDepth = $bitDepth
        PageSize = $pageSize
    }
}

# Optimizează imagine PNG
function Optimize-PngImage {
    param (
        [string]$FilePath,
        [int]$CompressionLevel = 9,
        [int]$CompressionFilter = 5
    )
    
    if (-not (Test-Path $FilePath)) {
        Write-Warning "Fișierul nu există: $FilePath"
        return $null
    }
    
    $originalSize = (Get-Item $FilePath).Length
    
    & magick $FilePath `
        -define png:compression-level=$CompressionLevel `
        -define png:compression-filter=$CompressionFilter `
        $FilePath
    
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Eșec la optimizarea imaginii: $FilePath"
        return $null
    }
    
    $optimizedSize = (Get-Item $FilePath).Length
    $compressionRatio = if ($originalSize -gt 0) {
        [math]::Round(($originalSize - $optimizedSize) / $originalSize * 100, 1)
    } else { 0 }
    
    return @{
        OriginalSizeMB   = [math]::Round($originalSize / 1MB, 2)
        OptimizedSizeMB  = [math]::Round($optimizedSize / 1MB, 2)
        CompressionRatio = $compressionRatio
    }
}

# Obține informații despre imagine
function Get-ImageInfo {
    param (
        [string]$FilePath
    )
    
    $imageInfo = & magick identify -format "%w %h %b" $FilePath 2>$null
    
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($imageInfo)) {
        Write-Warning "Nu am putut obține informații despre imagine: $FilePath"
        return $null
    }
    
    $parts = $imageInfo -split '\s+'
    
    return @{
        Width  = [int]$parts[0]
        Height = [int]$parts[1]
        Size   = $parts[2]
    }
}

# Creează structura de foldere pentru album
function New-AlbumStructure {
    param (
        [string]$AlbumPath,
        [switch]$IncludeProcessed,
        [switch]$IncludeMetadata
    )
    
    $folders = @("Raw")
    
    if ($IncludeProcessed) {
        $folders += "Processed"
    }
    
    if ($IncludeMetadata) {
        $folders += "Metadata"
    }
    
    foreach ($folder in $folders) {
        $folderPath = Join-Path $AlbumPath $folder
        if (-not (Test-Path $folderPath)) {
            New-Item -ItemType Directory -Path $folderPath -Force | Out-Null
            Write-Host "✓ Creat folder: $folderPath" -ForegroundColor Green
        }
    }
    
    return $AlbumPath
}

# Detectează numărul ultimei fotografii scanate
function Get-LastPhotoNumber {
    param (
        [string]$FolderPath,
        [string]$AlbumName
    )
    
    $existingFiles = Get-ChildItem -Path $FolderPath -Filter "$AlbumName*.png" -ErrorAction SilentlyContinue |
        Sort-Object Name
    
    if ($existingFiles.Count -eq 0) {
        return @{
            Count           = 0
            LastNumber      = 0
            NextNumber      = 1
            ExistingFiles   = @()
        }
    }
    
    $lastFile = $existingFiles | Select-Object -Last 1
    $lastNumber = 0
    
    # Încearcă să extragă numărul din numele fișierului
    if ($lastFile.BaseName -match '_p(\d+)') {
        $lastNumber = [int]$matches[1]
    }
    elseif ($lastFile.BaseName -match '_part(\d+)') {
        # Pentru fișiere split
        $lastNumber = [int]$matches[1]
    }
    
    return @{
        Count           = $existingFiles.Count
        LastNumber      = $lastNumber
        NextNumber      = $lastNumber + 1
        ExistingFiles   = $existingFiles
        LastFile        = $lastFile
    }
}

# Progress bar pentru operații lungi
function Show-ScanProgress {
    param (
        [int]$CurrentPhoto,
        [int]$TotalPhotos,
        [string]$Activity = "Scanare fotografii",
        [string]$Status = "În progres..."
    )
    
    if ($TotalPhotos -gt 0) {
        $percentComplete = [math]::Min(100, [math]::Round(($CurrentPhoto / $TotalPhotos) * 100, 0))
        Write-Progress -Activity $Activity -Status $Status -PercentComplete $percentComplete
    }
    else {
        Write-Progress -Activity $Activity -Status $Status
    }
}

# Export funcțiile pentru a fi disponibile în alte script-uri
Export-ModuleMember -Function @(
    'Get-ScanDefaults',
    'Save-ScanDefaults',
    'Get-Naps2Path',
    'Select-ScanDriver',
    'Select-ScanDevice',
    'Get-ScanSettings',
    'Optimize-PngImage',
    'Get-ImageInfo',
    'New-AlbumStructure',
    'Get-LastPhotoNumber',
    'Show-ScanProgress'
)
