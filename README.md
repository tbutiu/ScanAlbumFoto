# Scanare Album Foto

Acest proiect vizează digitalizarea și procesarea pozelor dintr-un album foto. Utilizează scripturi PowerShell pentru scanare automată și **autocrop optimizat** al imaginilor.

## Funcționalități

- **Scanare automată**: 300 DPI, color, format A4
- **Autocrop inteligent**: Decupează automat zona cu poză din scanarea mare
- **Optimizare**: Redimensionare și compresie pentru spațiu eficient
- **Procesare batch**: Poate procesa sute de poze simultan

## Limitări

⚠️ **NU elimină background-ul ALB/CENUȘIU al hârtiei scanate!**
Pentru eliminare background alb, folosește:

- Adobe Photoshop (magic wand/magnetic lasso)
- GIMP cu plugin-uri de eliminare background
- Online tools: Remove.bg, Adobe Express
- AI tools: Adobe Firefly, Canva Magic Studio

## Structura Proiectului

- **Scripts/**: Script-uri PowerShell pentru automatizare completă
  - `Setup-System.ps1`: Verificare sistem și tool-uri
  - `Scan-Simple.ps1`: Scanare interactivă optimizată
  - `Scan.ps1`: Scanare avansată cu configurare flexibilă
  - `ReScan.ps1`: Rescanează poze individuale
  - `Process-Images.ps1`: **Autocrop și optimizare imagini** (NU eliminare background alb)
- **Tools/**: Ghiduri și configurații pentru Samsung M2070
- **Agents.md**: Ghid detaliat pentru agenți AI
- **.github/**: Workflow-uri GitHub Actions pentru procesare automată

## Cerințe Sistem

- **Scanner**: Samsung M2070 (sau compatibil)
- **Software**:
  - NAPS2 (scanare)
  - ImageMagick (procesare imagini)
- **Sistem de operare**: Windows 10/11

## Instalare și Setup

1. **Clonează repository-ul**:

   ```bash
   git clone <repository-url>
   cd scanare-album-foto
   ```

2. **Rulează setup-ul sistemului**:

   ```powershell
   .\Scripts\Setup-System.ps1
   ```

3. **Instalează dependențele lipsă** (dacă sunt semnalate de setup)

## Workflow Utilizare

### 1. Pregătire Sistem

```powershell
.\Scripts\Setup-System.ps1
```

### 2. Scanare Album

```powershell
# Scanare interactivă (recomandat)
.\Scripts\Scan-Simple.ps1

# Sau scanare avansată
.\Scripts\Scan.ps1 -AlbumFolder "Album1" -AlbumName "Familie_2020"
```

### 3. Procesare Imagini (Autocrop)

```powershell
# Autocrop și optimizare automată
.\Scripts\Process-Images.ps1 -InputFolder "Album1\Familie_2020\Raw" -OutputFolder "Album1\Familie_2020\Processed"
```

**Ce face Process-Images.ps1:**

- ✅ Decupează automat zona cu poză din imaginea mare scanată
- ✅ Redimensionează la maximum 1920x1080 pixeli
- ✅ Optimizează calitate și dimensiune fișier
- ❌ NU elimină background-ul alb/cenușiu al hârtiei

## Structura Fișiere

Pentru fiecare album procesat:

```
AlbumX/
├── Titlu_Album/
│   ├── Raw/                # PNG scanate (300 DPI)
│   ├── Processed/          # Imagini autocrop și optimizate
│   ├── Metadata/           # JSON cu informații
│   └── Thumbnails/         # Preview-uri (opțional)
```

## Standards Tehnice

### Setări Scanner Optimizate

**Pentru poze mici (1/4 A4):**

```json
{
  "DPI": 600,
  "PageSize": "4.13x5.83in",
  "BitDepth": "color"
}
```

**Pentru poze medii (1/2 A4):**

```json
{
  "DPI": 600,
  "PageSize": "5.83x8.27in",
  "BitDepth": "color"
}
```

**Pentru poze mari (A4 complet):**

```json
{
  "DPI": 300,
  "PageSize": "a4",
  "BitDepth": "color"
}
```

### Dimensiuni Suportate

Scanner-ul Samsung M2070W suportă dimensiuni personalizate:

- Format: `[lățime]x[înălțime]in` (inch) sau `[lățime]x[înălțime]mm` (milimetri)
- Exemplu: `"4x6in"` pentru poze 4x6 inch, `"100x150mm"` pentru poze 100x150mm

### Workflow Optimizat

1. **Alege dimensiunea potrivită** pentru pozele tale
2. **Setează în `scan_defaults.env`** dimensiunea dorită
3. **Scanează direct** doar zona necesară (fără scanare A4 completă)
4. **Salvează în `Album/RAW/`** imaginile optimizate
5. **Procesează cu `Process-Images.ps1`** pentru fine-tuning final

- **Scanare**: 300 DPI optimizat pentru poze
- **Format**: PNG pentru arhivare
- **Dimensiune**: Maximum 5MB per poză
- **Procesare**: Eliminare automată background gol

## Troubleshooting

### Scanner nu este detectat

- Verifică conexiunea USB
- Instalează driver-ul Samsung M2070
- Folosește NAPS2 pentru testare

### Procesare imagini eșuează

- Verifică instalarea ImageMagick
- Asigură-te că e în PATH
- Testează manual: `magick --version`

### Calitate slabă

- Rescanează la DPI mai mare
- Verifică iluminarea scanner-ului
- Curăță geamul scanner-ului

## Contribuții

Pentru îmbunătățiri sau bug-uri, creați un issue sau pull request.

## Licență

Acest proiect este pentru uz personal.
