# Samsung M2070 - Ghid Rapid Utilizare pentru Albume Foto

## Comenzi Rapide

### 1. Verificare Sistem

```powershell
.\Scripts\Setup-System.ps1
```

### 2. Scanare Album Nou

```powershell
# Scanare completă cu procesare imagini
.\Scripts\Samsung-M2070-Scan.ps1 -AlbumFolder "Album1" -AlbumName "Familie_2020" -ContentType "Photos" -ProcessImages

# Scanare doar imagini (mai rapidă)
.\Scripts\Samsung-M2070-Scan.ps1 -AlbumFolder "Album2" -AlbumName "Evenimente_2021" -ContentType "Photos"
```

### 3. Procesare Batch Imagini

```powershell
.\Scripts\Process-Images.ps1 -InputFolder "Album1\Familie_2020\Raw" -OutputFolder "Album1\Familie_2020\Processed"
```

## Workflow Tipic

### Pentru un album nou:

1. **Rulează setup** (prima dată)

```powershell
.\Scripts\Setup-System.ps1
```

2. **Scanează albumul**

```powershell
.\Scripts\Samsung-M2070-Scan.ps1 -AlbumFolder "Album1" -AlbumName "Numele_Albumului" -ContentType "Photos" -ProcessImages
```

3. **Verifică rezultatele** în folderul creat:
   - `Raw/` - scanările originale
   - `Processed/` - imagini procesate (background eliminat)
   - `Metadata/` - informații despre scanare

## Tipuri de Conținut

- **Photos**: Optimizat pentru fotografii (300 DPI, Color)
- **Documents**: Optimizat pentru documente cu text (600 DPI, Color)

## Soluții Probleme Comune

### Scanner nu este detectat

```powershell
# Verifică dacă driver-ul este instalat
Get-WmiObject -Class Win32_Printer | Where-Object { $_.Name -like "*M2070*" }
```

### Calitate scanare slabă

- Curăță geamul scannerului
- Verifică setările de luminozitate/contrast
- Folosește "Photos" pentru fotografii color

### Procesare imagini nu funcționează

```powershell
# Testează ImageMagick
magick -version
```

### Imagini prea mari

```powershell
# Procesează pentru eliminare background și optimizare
.\Scripts\Process-Images.ps1 -InputFolder "path" -OutputFolder "processed"
```

## Configurări Samsung M2070

### Prin NAPS2:

1. Deschide NAPS2
2. New Profile → "Samsung M2070 Photos"
3. Device: Samsung M2070 Series
4. Page Size: A4
5. Resolution: 300 DPI
6. Bit Depth: Color (24-bit) pentru fotografii
7. Salvează profilul

### Prin Samsung Easy Printer Manager:

1. Deschide Samsung Easy Printer Manager
2. Scan → Advanced Settings
3. Resolution: 300 DPI
4. Color Mode: True Color
5. File Format: PNG pentru calitate maximă
6. Apply settings

## Tips & Tricks

### Scanare mai rapidă:

- Folosește "Photos" mode pentru fotografii (300 DPI)
- Grupează fotografiile similare
- Pregătește toate fotografiile înainte

### Calitate mai bună:

- Scanează la 300 DPI pentru fotografii
- Folosește Color pentru fotografii color
- Verifică orientarea fotografiilor

### Imagini mai mici:

- Aplică eliminare background după scanare
- Folosește compresie PNG optimizată
- Procesează în batch cu Process-Images.ps1

## Hotkeys și Comenzi Rapide

```powershell
# Alias utile (adaugă în $PROFILE)
Set-Alias scan ".\Scripts\Samsung-M2070-Scan.ps1"
Set-Alias setup ".\Scripts\Setup-System.ps1"
Set-Alias process ".\Scripts\Process-Images.ps1"

# Exemplu de utilizare după alias
scan -AlbumFolder "Album1" -AlbumName "Test" -ContentType "Photos" -ProcessImages
```
