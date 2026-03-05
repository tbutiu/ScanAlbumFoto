# Extract-Photos.ps1
# Extrage automat pozele individuale dintr-o imagine scanată care conține multiple fotografii
# Folosește ImageMagick pentru detecție și extragere automată

param(
    [Parameter(Mandatory=$true)]
    [string]$InputImage,
    
    [Parameter(Mandatory=$false)]
    [string]$OutputFolder,
    
    [Parameter(Mandatory=$false)]
    [int]$MinWidth = 200,
    
    [Parameter(Mandatory=$false)]
    [int]$MinHeight = 200,
    
    [Parameter(Mandatory=$false)]
    [int]$FuzzPercentage = 15,
    
    [Parameter(Mandatory=$false)]
    [string]$AlbumName,
    
    [Parameter(Mandatory=$false)]
    [int]$StartNumber = 1,
    
    [Parameter(Mandatory=$false)]
    [switch]$KeepOriginal,
    
    [Parameter(Mandatory=$false)]
    [switch]$Optimize
)

# Import ScanUtils pentru funcții comune
Import-Module (Join-Path $PSScriptRoot "ScanUtils.psm1") -Force

Write-Host "╔═══════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║   EXTRAGERE AUTOMATĂ FOTOGRAFII DIN IMAGINE SCANATĂ  ║" -ForegroundColor Cyan
Write-Host "╚═══════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# Verifică că fișierul de intrare există
if (-not (Test-Path $InputImage)) {
    Write-Error "Fișierul nu există: $InputImage"
    exit 1
}

# Configurare output folder
if ([string]::IsNullOrWhiteSpace($OutputFolder)) {
    $inputFile = Get-Item $InputImage
    $OutputFolder = Join-Path $inputFile.Directory.FullName "Extracted"
}

# Creează folder de output
if (-not (Test-Path $OutputFolder)) {
    New-Item -ItemType Directory -Path $OutputFolder -Force | Out-Null
    Write-Host "✓ Creat folder output: $OutputFolder" -ForegroundColor Green
}

# Verifică ImageMagick
$magickPath = Get-Command magick -ErrorAction SilentlyContinue
if (-not $magickPath) {
    Write-Error "ImageMagick nu este instalat sau nu este în PATH!"
    Write-Host "Descarcă și instalează de la: https://imagemagick.org/script/download.php" -ForegroundColor Yellow
    exit 1
}

Write-Host "Input: $InputImage" -ForegroundColor Gray
Write-Host "Output: $OutputFolder" -ForegroundColor Gray
Write-Host "Dimensiune minimă: ${MinWidth}x${MinHeight} px" -ForegroundColor Gray
Write-Host "Fuzz tolerance: $FuzzPercentage%" -ForegroundColor Gray
Write-Host ""

# Configurare nume album
if ([string]::IsNullOrWhiteSpace($AlbumName)) {
    $inputFileName = (Get-Item $InputImage).BaseName
    $AlbumName = Read-Host "Nume album pentru fotografii (default: $inputFileName)"
    if ([string]::IsNullOrWhiteSpace($AlbumName)) {
        $AlbumName = $inputFileName
    }
}

Write-Host "=== PASUL 1: Analiză imagine pentru detecție zone ===" -ForegroundColor Yellow

# Obține informații despre imagine
$imageInfo = Get-ImageInfo -FilePath $InputImage
if ($imageInfo) {
    Write-Host "Dimensiuni imagine: $($imageInfo.Width)x$($imageInfo.Height) px" -ForegroundColor Cyan
    Write-Host "Dimensiune fișier: $($imageInfo.Size)" -ForegroundColor Cyan
}

Write-Host ""
Write-Host "=== PASUL 2: Procesare cu ImageMagick - Detecție zone ===" -ForegroundColor Yellow

# Metodă 1: Folosește connected-components pentru a detecta zone distincte
Write-Host "➤ Detectez zone distincte în imagine..." -ForegroundColor Gray

# Creează o versiune temporară procesată pentru analiza zonelor
$tempProcessed = Join-Path $env:TEMP "scan_temp_processed.png"

# Pre-procesare: Conversia la alb-negru și threshold pentru a evidenția fotografiile
& magick $InputImage `
    -colorspace Gray `
    -negate `
    -threshold 50% `
    $tempProcessed

if ($LASTEXITCODE -ne 0) {
    Write-Error "Eșec la pre-procesarea imaginii!"
    exit 1
}

Write-Host "✓ Pre-procesare completă" -ForegroundColor Green

# Metodă 2: Folosește 'trim' pentru a găsi zonele non-albe
# și apoi sub-divide imaginea în fotografii individuale
Write-Host ""
Write-Host "=== PASUL 3: Extragere fotografii individuale ===" -ForegroundColor Yellow

# Strategy: Folosim ImageMagick's connected-components analysis
# pentru a identifica și extrage fiecare regiune distinctă

$extractedCount = 0
$tempDir = Join-Path $env:TEMP "photo_extract_$([guid]::NewGuid().ToString().Substring(0,8))"
New-Item -ItemType Directory -Path $tempDir -Force | Out-Null

try {
    # Folosim connected-components pentru a identifica regiuni
    # Acest lucru creează o listă de zone conectate în imagine
    Write-Host "➤ Analizez componente conectate..." -ForegroundColor Gray
    
    # Creează o mască a zonelor non-albe
    $maskFile = Join-Path $tempDir "mask.png"
    
    & magick $InputImage `
        -fuzz ${FuzzPercentage}% `
        -fill white `
        +opaque white `
        -fill black `
        -opaque white `
        -negate `
        $maskFile
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Mască creată" -ForegroundColor Green
        
        # Utilizăm morphology pentru a curăța zgomotul și a conecta pixelii apropiați
        $cleanMaskFile = Join-Path $tempDir "mask_clean.png"
        
        & magick $maskFile `
            -morphology Close Rectangle:5x5 `
            -morphology Open Rectangle:3x3 `
            $cleanMaskFile
        
        # Găsește connected components (regiuni distincte)
        Write-Host "➤ Identificare regiuni distincte..." -ForegroundColor Gray
        
        # Folosim 'connected-components' pentru a obține date despre fiecare regiune
        $ccOutput = & magick $cleanMaskFile `
            -define connected-components:verbose=true `
            -define connected-components:area-threshold=$($MinWidth * $MinHeight) `
            -connected-components 8 `
            -auto-level `
            "null:" 2>&1
        
        # Parse output pentru coordonate
        $regions = @()
        $ccOutput | ForEach-Object {
            if ($_ -match 'Objects \(id: bounding-box centroid area mean-color\):') {
                # Header line, skip
                return
            }
            
            # Format: 0: 1920x1080+0+0 959.5,539.5 2073600 srgb(0,0,0)
            if ($_ -match '^\s*\d+:\s+(\d+)x(\d+)\+(\d+)\+(\d+)') {
                $width = [int]$matches[1]
                $height = [int]$matches[2]
                $x = [int]$matches[3]
                $y = [int]$matches[4]
                
                # Filtrează regiuni prea mici
                if ($width -ge $MinWidth -and $height -ge $MinHeight) {
                    $regions += @{
                        Width = $width
                        Height = $height
                        X = $x
                        Y = $y
                    }
                }
            }
        }
        
        Write-Host "✓ Găsite $($regions.Count) regiuni potrivite criteriilor" -ForegroundColor Green
        
        if ($regions.Count -eq 0) {
            Write-Host ""
            Write-Host "⚠️  Nu am găsit fotografii distincte folosind metoda connected-components." -ForegroundColor Yellow
            Write-Host "   Încerc metoda alternativă cu trim și split automat..." -ForegroundColor Yellow
            Write-Host ""
            
            # Metodă alternativă: trim și split
            # Această metodă funcționează mai bine pentru fotografii aranjate într-un grid
            
            # Mai întâi, eliminăm margini albe din jur
            $trimmedFile = Join-Path $tempDir "trimmed.png"
            & magick $InputImage -fuzz ${FuzzPercentage}% -trim +repage $trimmedFile
            
            if (Test-Path $trimmedFile) {
                Write-Host "✓ Imagine trimmed creată" -ForegroundColor Green
                
                # Încercăm să detectăm separatori orizontali și verticali (linii albe/goale)
                # Pentru simplitate, vom folosi o abordare bazată pe crop manual ghidat
                
                Write-Host ""
                Write-Host "=== METODĂ ALTERNATIVĂ: Extragere Ghidată ===" -ForegroundColor Yellow
                Write-Host ""
                Write-Host "Imaginea a fost procesată. Câte fotografii sunt în imagine?" -ForegroundColor Cyan
                $photoCount = Read-Host "Număr fotografii"
                $photoCount = [int]$photoCount
                
                if ($photoCount -gt 0) {
                    Write-Host ""
                    Write-Host "Cum sunt aranjate fotografiile?" -ForegroundColor Cyan
                    Write-Host "  1. Grid (linii și coloane)" -ForegroundColor White
                    Write-Host "  2. Orizontal (unul lângă altul)" -ForegroundColor White
                    Write-Host "  3. Vertical (unul sub altul)" -ForegroundColor White
                    Write-Host "  4. Manual (specifici coordonate pentru fiecare)" -ForegroundColor White
                    
                    $layoutChoice = Read-Host "Alegere (1-4)"
                    
                    $trimmedInfo = Get-ImageInfo -FilePath $trimmedFile
                    $imgWidth = $trimmedInfo.Width
                    $imgHeight = $trimmedInfo.Height
                    
                    switch ($layoutChoice) {
                        '1' {
                            # Grid layout
                            $rows = Read-Host "Câte rânduri?"
                            $cols = Read-Host "Câte coloane?"
                            $rows = [int]$rows
                            $cols = [int]$cols
                            
                            $tileWidth = [math]::Floor($imgWidth / $cols)
                            $tileHeight = [math]::Floor($imgHeight / $rows)
                            
                            Write-Host "Dimensiune fiecare celulă: ${tileWidth}x${tileHeight}" -ForegroundColor Gray
                            
                            $photoNum = $StartNumber
                            for ($row = 0; $row -lt $rows; $row++) {
                                for ($col = 0; $col -lt $cols; $col++) {
                                    $x = $col * $tileWidth
                                    $y = $row * $tileHeight
                                    
                                    $outputFile = Join-Path $OutputFolder "${AlbumName}_p$('{0:D3}' -f $photoNum).png"
                                    
                                    Write-Host "  Extrag poză $photoNum (poziție: row=$row, col=$col)..." -ForegroundColor Gray
                                    
                                    & magick $trimmedFile `
                                        -crop "${tileWidth}x${tileHeight}+${x}+${y}" `
                                        +repage `
                                        -fuzz ${FuzzPercentage}% `
                                        -trim `
                                        +repage `
                                        $outputFile
                                    
                                    if ($LASTEXITCODE -eq 0 -and (Test-Path $outputFile)) {
                                        if ($Optimize) {
                                            $result = Optimize-PngImage -FilePath $outputFile
                                            Write-Host "    ✓ Poză $photoNum: $($result.OptimizedSizeMB) MB (compresie $($result.CompressionRatio)%)" -ForegroundColor Green
                                        } else {
                                            $size = (Get-Item $outputFile).Length / 1MB
                                            Write-Host "    ✓ Poză $photoNum: $([math]::Round($size, 2)) MB" -ForegroundColor Green
                                        }
                                        $extractedCount++
                                    }
                                    
                                    $photoNum++
                                }
                            }
                        }
                        
                        '2' {
                            # Orizontal layout
                            $tileWidth = [math]::Floor($imgWidth / $photoCount)
                            Write-Host "Lățime fiecare poză: $tileWidth px" -ForegroundColor Gray
                            
                            $photoNum = $StartNumber
                            for ($i = 0; $i -lt $photoCount; $i++) {
                                $x = $i * $tileWidth
                                $outputFile = Join-Path $OutputFolder "${AlbumName}_p$('{0:D3}' -f $photoNum).png"
                                
                                Write-Host "  Extrag poză $photoNum..." -ForegroundColor Gray
                                
                                & magick $trimmedFile `
                                    -crop "${tileWidth}x${imgHeight}+${x}+0" `
                                    +repage `
                                    -fuzz ${FuzzPercentage}% `
                                    -trim `
                                    +repage `
                                    $outputFile
                                
                                if ($LASTEXITCODE -eq 0 -and (Test-Path $outputFile)) {
                                    if ($Optimize) {
                                        $result = Optimize-PngImage -FilePath $outputFile
                                        Write-Host "    ✓ Poză $photoNum: $($result.OptimizedSizeMB) MB (compresie $($result.CompressionRatio)%)" -ForegroundColor Green
                                    } else {
                                        $size = (Get-Item $outputFile).Length / 1MB
                                        Write-Host "    ✓ Poză $photoNum: $([math]::Round($size, 2)) MB" -ForegroundColor Green
                                    }
                                    $extractedCount++
                                }
                                
                                $photoNum++
                            }
                        }
                        
                        '3' {
                            # Vertical layout
                            $tileHeight = [math]::Floor($imgHeight / $photoCount)
                            Write-Host "Înălțime fiecare poză: $tileHeight px" -ForegroundColor Gray
                            
                            $photoNum = $StartNumber
                            for ($i = 0; $i -lt $photoCount; $i++) {
                                $y = $i * $tileHeight
                                $outputFile = Join-Path $OutputFolder "${AlbumName}_p$('{0:D3}' -f $photoNum).png"
                                
                                Write-Host "  Extrag poză $photoNum..." -ForegroundColor Gray
                                
                                & magick $trimmedFile `
                                    -crop "${imgWidth}x${tileHeight}+0+${y}" `
                                    +repage `
                                    -fuzz ${FuzzPercentage}% `
                                    -trim `
                                    +repage `
                                    $outputFile
                                
                                if ($LASTEXITCODE -eq 0 -and (Test-Path $outputFile)) {
                                    if ($Optimize) {
                                        $result = Optimize-PngImage -FilePath $outputFile
                                        Write-Host "    ✓ Poză $photoNum: $($result.OptimizedSizeMB) MB (compresie $($result.CompressionRatio)%)" -ForegroundColor Green
                                    } else {
                                        $size = (Get-Item $outputFile).Length / 1MB
                                        Write-Host "    ✓ Poză $photoNum: $([math]::Round($size, 2)) MB" -ForegroundColor Green
                                    }
                                    $extractedCount++
                                }
                                
                                $photoNum++
                            }
                        }
                        
                        '4' {
                            # Manual crop
                            Write-Host "Pentru fiecare poză, specifică coordonatele și dimensiunile." -ForegroundColor Cyan
                            Write-Host "Format: lățime înălțime x y (ex: 800 600 100 100)" -ForegroundColor Gray
                            Write-Host "Dimensiuni imagine: ${imgWidth}x${imgHeight}" -ForegroundColor Gray
                            
                            $photoNum = $StartNumber
                            for ($i = 1; $i -le $photoCount; $i++) {
                                Write-Host ""
                                $coords = Read-Host "Poză $i (lățime înălțime x y, sau 'skip')"
                                
                                if ($coords -eq 'skip') {
                                    continue
                                }
                                
                                $parts = $coords -split '\s+'
                                if ($parts.Count -eq 4) {
                                    $w = [int]$parts[0]
                                    $h = [int]$parts[1]
                                    $x = [int]$parts[2]
                                    $y = [int]$parts[3]
                                    
                                    $outputFile = Join-Path $OutputFolder "${AlbumName}_p$('{0:D3}' -f $photoNum).png"
                                    
                                    & magick $trimmedFile `
                                        -crop "${w}x${h}+${x}+${y}" `
                                        +repage `
                                        -fuzz ${FuzzPercentage}% `
                                        -trim `
                                        +repage `
                                        $outputFile
                                    
                                    if ($LASTEXITCODE -eq 0 -and (Test-Path $outputFile)) {
                                        if ($Optimize) {
                                            $result = Optimize-PngImage -FilePath $outputFile
                                            Write-Host "    ✓ Poză $photoNum: $($result.OptimizedSizeMB) MB (compresie $($result.CompressionRatio)%)" -ForegroundColor Green
                                        } else {
                                            $size = (Get-Item $outputFile).Length / 1MB
                                            Write-Host "    ✓ Poză $photoNum: $([math]::Round($size, 2)) MB" -ForegroundColor Green
                                        }
                                        $extractedCount++
                                    }
                                    
                                    $photoNum++
                                }
                            }
                        }
                    }
                }
            }
        }
        else {
            # Extragem fotografiile pe baza regiunilor detectate
            $photoNum = $StartNumber
            $sortedRegions = $regions | Sort-Object { $_.Y }, { $_.X }
            
            foreach ($region in $sortedRegions) {
                $outputFile = Join-Path $OutputFolder "${AlbumName}_p$('{0:D3}' -f $photoNum).png"
                
                Write-Host "  Extrag poză $photoNum ($($region.Width)x$($region.Height) la $($region.X),$($region.Y))..." -ForegroundColor Gray
                
                # Crop regiunea din imaginea originală
                & magick $InputImage `
                    -crop "$($region.Width)x$($region.Height)+$($region.X)+$($region.Y)" `
                    +repage `
                    -fuzz ${FuzzPercentage}% `
                    -trim `
                    +repage `
                    $outputFile
                
                if ($LASTEXITCODE -eq 0 -and (Test-Path $outputFile)) {
                    # Optimizare opțională
                    if ($Optimize) {
                        $result = Optimize-PngImage -FilePath $outputFile
                        Write-Host "    ✓ Poză $photoNum: $($result.OptimizedSizeMB) MB (compresie $($result.CompressionRatio)%)" -ForegroundColor Green
                    } else {
                        $size = (Get-Item $outputFile).Length / 1MB
                        Write-Host "    ✓ Poză $photoNum: $([math]::Round($size, 2)) MB" -ForegroundColor Green
                    }
                    
                    $extractedCount++
                    $photoNum++
                }
                else {
                    Write-Warning "Eșec la extragerea pozei $photoNum"
                }
            }
        }
    }
    else {
        Write-Error "Eșec la crearea măștii de detecție!"
    }
}
finally {
    # Curățare fișiere temporare
    if (Test-Path $tempDir) {
        Remove-Item -Path $tempDir -Recurse -Force -ErrorAction SilentlyContinue
    }
    
    if (Test-Path $tempProcessed) {
        Remove-Item -Path $tempProcessed -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "╔═══════════════════════════════════════════════════════╗" -ForegroundColor Green
Write-Host "║              EXTRAGERE COMPLETĂ                       ║" -ForegroundColor Green
Write-Host "╚═══════════════════════════════════════════════════════╝" -ForegroundColor Green
Write-Host ""
Write-Host "✓ Extrase $extractedCount fotografii" -ForegroundColor Green
Write-Host "✓ Salvate în: $OutputFolder" -ForegroundColor Green

if (-not $KeepOriginal) {
    Write-Host ""
    $deleteOriginal = Read-Host "Ștergi imaginea originală? (y/N)"
    if ($deleteOriginal -eq 'y' -or $deleteOriginal -eq 'Y') {
        Remove-Item -Path $InputImage -Force
        Write-Host "✓ Imaginea originală a fost ștearsă" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host "Toate pozele au fost extrase cu succes! 📸" -ForegroundColor Cyan
