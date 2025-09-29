# Script Scanare Simplu Samsung M2070 - Album Foto
# PowerShell script pentru scanarea poză cu poză

Write-Host "=== SCANARE ALBUM FOTO SAMSUNG M2070 ===" -ForegroundColor Cyan
Write-Host ""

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
Select-Object -First 5  # Maximum 5 albume

Write-Host ""
Write-Host "=== ALEGERE ALBUM ===" -ForegroundColor Yellow

if ($existingAlbums.Count -eq 0) {
    # Nu există albume, cere nume nou
    Write-Host "Nu există albume scanate în $albumFolder" -ForegroundColor Gray
    $albumName = Read-Host "Numele albumului nou (fără spații, folosește _ )"
    if ([string]::IsNullOrWhiteSpace($albumName)) {
        Write-Error "Trebuie să introduci un nume pentru album!"
        exit 1
    }
}
elseif ($existingAlbums.Count -eq 1) {
    # Un singur album existent
    $singleAlbum = $existingAlbums[0].Name
    Write-Host "Găsit un album existent:" -ForegroundColor Green
    Write-Host "  1. $singleAlbum" -ForegroundColor White
    Write-Host ""
    $choice = Read-Host "Alege: ENTER pentru '$singleAlbum' sau nume nou"

    if ([string]::IsNullOrWhiteSpace($choice)) {
        $albumName = $singleAlbum
        Write-Host "➤ Ales: $albumName" -ForegroundColor Green
    }
    else {
        $albumName = $choice
        Write-Host "➤ Album nou: $albumName" -ForegroundColor Green
    }
}
else {
    # Multiple albume existente
    Write-Host "Găsite $($existingAlbums.Count) albume existente:" -ForegroundColor Green
    for ($i = 0; $i -lt $existingAlbums.Count; $i++) {
        Write-Host "  $($i + 1). $($existingAlbums[$i].Name)" -ForegroundColor White
    }
    Write-Host ""

    do {
        $choice = Read-Host "Alege: numărul (1-$($existingAlbums.Count)) sau numele unui album nou"

        # Verifică dacă este un număr valid
        if ($choice -match '^\d+$') {
            $choiceNum = [int]$choice
            if ($choiceNum -ge 1 -and $choiceNum -le $existingAlbums.Count) {
                $albumName = $existingAlbums[$choiceNum - 1].Name
                Write-Host "➤ Ales: $albumName" -ForegroundColor Green
                break
            }
            else {
                Write-Host "⚠️  Numărul trebuie să fie între 1 și $($existingAlbums.Count)" -ForegroundColor Red
                continue
            }
        }
        elseif (-not [string]::IsNullOrWhiteSpace($choice)) {
            # Nume nou de album
            $albumName = $choice
            Write-Host "➤ Album nou: $albumName" -ForegroundColor Green
            break
        }
        else {
            Write-Host "⚠️  Introduceți un număr sau numele unui album nou" -ForegroundColor Red
        }
    } while ($true)
}

# Creează folderul pentru album și subfolder Raw
$albumPath = Join-Path $albumFolder $albumName
$rawPath = Join-Path $albumPath "Raw"

if (-not (Test-Path $rawPath)) {
    New-Item -ItemType Directory -Path $rawPath -Force | Out-Null
    Write-Host "Creat folder: $rawPath" -ForegroundColor Green
}

Write-Host ""
Write-Host "=== CONFIGURARE SCANARE ===" -ForegroundColor Yellow
Write-Host "Album: $albumName"
Write-Host "Locația: $rawPath"
Write-Host "Setări: 300 DPI, Color, A4, PNG"
Write-Host ""

# Verifică dacă NAPS2 este disponibil
$naps2Path = "C:\Program Files\NAPS2\NAPS2.Console.exe"
if (-not (Test-Path $naps2Path)) {
    Write-Error "NAPS2 nu este instalat la $naps2Path"
    Write-Host "Instalează NAPS2 de la: https://www.naps2.com/" -ForegroundColor Yellow
    exit 1
}

Write-Host "Pregătește prima poză pe scanner..." -ForegroundColor Cyan

# Detectează dacă există deja poze scanate și continuă de acolo
$existingFiles = Get-ChildItem -Path $rawPath -Filter "$albumName*.png" -ErrorAction SilentlyContinue | Sort-Object Name
if ($existingFiles.Count -gt 0) {
    # Găsește ultima poză scanată
    $lastFile = $existingFiles | Select-Object -Last 1
    $lastPhotoNumber = [int]($lastFile.BaseName -replace ".*_p(\d+)", '$1')
    $startPhotoNumber = $lastPhotoNumber + 1

    Write-Host ""
    Write-Host "⚠️  GĂSITE $($existingFiles.Count) POZE DEJA SCANATE!" -ForegroundColor Yellow
    Write-Host "Ultima poză: $($lastFile.Name) (poza $lastPhotoNumber)" -ForegroundColor Gray
    Write-Host "Voi continua cu poza $startPhotoNumber" -ForegroundColor Green
    Write-Host ""

    foreach ($file in $existingFiles) {
        $size = [math]::Round($file.Length / 1MB, 2)
        Write-Host "  📄 $($file.Name) ($size MB)" -ForegroundColor Gray
    }
    Write-Host ""
    Write-Host "Pregătește poza $startPhotoNumber pe scanner..." -ForegroundColor Cyan
}
else {
    Write-Host "Nu există poze scanate anterior. Încep cu poza 1." -ForegroundColor Green
    $startPhotoNumber = 1
}

Read-Host "Apasă ENTER pentru a începe/continua scanarea"

$photoNumber = $startPhotoNumber
$continueScanning = $true

while ($continueScanning) {
    # Numele fișierului cu numerotare
    $fileName = "{0}_p{1:D3}.png" -f $albumName, $photoNumber
    $filePath = Join-Path $rawPath $fileName

    # Verifică dacă fișierul există deja și sări-l
    if (Test-Path $filePath) {
        Write-Host "📄 Poza $photoNumber există deja: $fileName" -ForegroundColor Yellow
        $photoNumber++
        continue
    }

    Write-Host ""
    Write-Host "=== SCANEZ POZA $photoNumber ===" -ForegroundColor Cyan

    # Debug: Verifică dispozitivele disponibile și forțează M2070
    Write-Host "Verifică dispozitivele TWAIN disponibile..." -ForegroundColor Gray
    $availableDevices = & $naps2Path --driver twain --listdevices
    Write-Host "Dispozitive găsite:" -ForegroundColor Gray
    $availableDevices | ForEach-Object { Write-Host "  - $_" -ForegroundColor Gray }

    # Forțează folosirea EXACT a dispozitivului M2070 Series (nu SCX)
    $m2070Device = "Samsung M2070 Series"

    Write-Host "FORȚEZ folosirea dispozitivului: $m2070Device" -ForegroundColor Yellow

    # Argumentele pentru NAPS2 (sintaxa corectă)
    $napsArgs = @(
        "-o", "`"$filePath`"",
        "--driver", "twain",
        "--device", "`"$m2070Device`"",
        "--dpi", "300",
        "--bitdepth", "color",
        "--pagesize", "a4",
        "--verbose"

    )

    Write-Host "Argumentele NAPS2: $($napsArgs -join ' ')" -ForegroundColor Gray

    try {
        # Rulează NAPS2
        $process = Start-Process -FilePath $naps2Path -ArgumentList $napsArgs -Wait -NoNewWindow -PassThru -ErrorAction Stop

        if ($process.ExitCode -eq 0 -and (Test-Path $filePath)) {
            # Verifică dimensiunea fișierului
            $fileSize = [math]::Round((Get-Item $filePath).Length / 1MB, 2)
            Write-Host "✅ Poza $photoNumber scanată cu succes!" -ForegroundColor Green
            Write-Host "   Fișier: $fileName ($fileSize MB)" -ForegroundColor Gray

            # OPTIMIZARE: Comprimă imaginea pentru a reduce dimensiunea
            Write-Host "   🔧 Optimizez imaginea..." -ForegroundColor Gray
            $originalSize = (Get-Item $filePath).Length

            try {
                # Comprimă PNG-ul cu setări optime
                & magick $filePath -define png:compression-level=9 -define png:compression-filter=5 $filePath

                $optimizedSize = (Get-Item $filePath).Length
                $compressionRatio = [math]::Round(($originalSize - $optimizedSize) / $originalSize * 100, 1)
                $optimizedSizeMB = [math]::Round($optimizedSize / 1MB, 2)

                if ($compressionRatio -gt 0) {
                    Write-Host "   📦 Comprimat: $optimizedSizeMB MB (reducere $compressionRatio%)" -ForegroundColor Green
                }
                else {
                    Write-Host "   📦 Imagine deja optimizată: $optimizedSizeMB MB" -ForegroundColor Gray
                }
            }
            catch {
                Write-Host "   ⚠️  Nu am putut optimiza imaginea: $($_.Exception.Message)" -ForegroundColor Yellow
            }

            $photoNumber++

            # Întreabă ce să facă
            Write-Host ""
            Write-Host "Ce vrei să faci?" -ForegroundColor Yellow
            Write-Host "1 - Continuă scanarea (următoarea poză) [DEFAULT]" -ForegroundColor White
            Write-Host "2 - Salvează și oprește" -ForegroundColor White

            do {
                $choice = Read-Host "Alege (1 sau 2, sau ENTER pentru continuare)"
                # Dacă nu introduce nimic (doar ENTER), setează default la "1"
                if ([string]::IsNullOrWhiteSpace($choice)) {
                    $choice = '1'
                }
            } while ($choice -notin @('1', '2'))

            switch ($choice) {
                '1' {
                    Write-Host ""
                    Write-Host "Pune următoarea poză pe scanner..." -ForegroundColor Cyan
                    Read-Host "Apasă ENTER când ești gata"
                    continue
                }
                '2' {
                    $continueScanning = $false
                }
            }
        }
        else {
            Write-Warning "Eroare la scanarea pozei $photoNumber!"
            Write-Host "Încearcă din nou? (y/n)" -ForegroundColor Yellow
            $retry = Read-Host
            if ($retry -ne 'y') {
                $continueScanning = $false
            }
        }
    }
    catch {
        Write-Error "Eroare la rularea NAPS2: $_"
        Write-Host "Verifică că scannerul este conectat și NAPS2 este instalat corect." -ForegroundColor Yellow
        $continueScanning = $false
    }
}

# Raport final
$totalPhotos = $photoNumber - 1
$allFiles = Get-ChildItem $rawPath -Filter "$albumName*.png" | Sort-Object Name

Write-Host ""
Write-Host "=== SCANARE COMPLETĂ ===" -ForegroundColor Green
Write-Host "Poze scanate: $totalPhotos" -ForegroundColor Yellow
Write-Host "Locația fișierelor: $rawPath" -ForegroundColor Yellow
Write-Host ""
Write-Host "Fișiere create:" -ForegroundColor White
foreach ($file in $allFiles) {
    $size = [math]::Round($file.Length / 1MB, 2)
    Write-Host "  📄 $($file.Name) ($size MB)" -ForegroundColor Gray
}

$totalSize = [math]::Round(($allFiles | Measure-Object Length -Sum).Sum / 1MB, 2)
Write-Host ""
Write-Host "Dimensiune totală: $totalSize MB" -ForegroundColor Yellow
Write-Host "Pentru a procesa imaginile (eliminare background), rulează:" -ForegroundColor Cyan
Write-Host "  .\Scripts\Process-Images.ps1 -InputFolder `"$rawPath`" -OutputFolder `"$albumPath\Processed`"" -ForegroundColor White 