# Scanare Album Foto

Acest proiect vizează digitalizarea și procesarea pozelor dintr-un album foto. Utilizează scripturi PowerShell pentru scanare automată și **autocrop optimizat** al imaginilor cu suport pentru multiple drivere de scanare.

## Funcționalități

- **Scanare flexibilă**: 300-600 DPI, color, format personalizabil
- **Multiple drivere**: TWAIN, WIA, eSCL pentru diferite tipuri de scanere
- **Autocrop inteligent**: Decupează automat zona cu poză din scanarea mare
- **Optimizare**: Redimensionare și compresie pentru spațiu eficient
- **Procesare batch**: Poate procesa sute de poze simultan
- **OCR integrat**: Extragere text din imagini cu Tesseract
- **Procesare PDF**: Optimizare și compresie PDF-uri

## Limitări

⚠️ **NU elimină background-ul ALB/CENUȘIU al hârtiei scanate!**
Pentru eliminare background alb, folosește:

- Adobe Photoshop (magic wand/magnetic lasso)
- GIMP cu plugin-uri de eliminare background
- Online tools: Remove.bg, Adobe Express
- AI tools: Adobe Firefly, Canva Magic Studio

## Structura Proiectului

- **Scripts/**: Script-uri PowerShell pentru automatizare completă
  - `Setup-System.ps1`: Verificare sistem și tool-uri (NAPS2, ImageMagick, Tesseract, Ghostscript)
  - `Scan-Simple.ps1`: Scanare interactivă optimizată cu detectare albume existente
  - `Scan.ps1` / `BeforeMultiScan.ps1`: Scanare avansată cu configurare flexibilă
  - `MultiScan.ps1`: Scanare în lot cu extragere automată
  - `BatchScan.ps1`: **NOU! Scanare batch optimizată cu extragere automată OpenCV** - Cel mai avansat!
  - `ReScan.ps1`: Rescanează poze individuale cu backup automat
  - `Extract-Photos.ps1`: **NOU! Extragere automată fotografii individuale din scanare** (PowerShell + ImageMagick)
  - `extract_photos_cv.py`: **NOU! Extragere automată cu detecție precisă** (Python + OpenCV)
  - `Process-Images.ps1`: **Autocrop și optimizare imagini** (NU eliminare background alb)
  - `OCR-Batch.ps1`: Procesare OCR în lot cu Tesseract
  - `Process-PDFs.ps1`: Optimizare și compresie PDF-uri
  - `ScanUtils.psm1`: Modul PowerShell cu funcții reutilizabile
  - `scan_defaults.env`: Configurație persistentă pentru setări scanner
- **Docs/**: Documentație completă și ghiduri detaliate
  - `Agents.md`: Ghid detaliat pentru agenți AI (mutat în rădăcină pentru vizibilitate)
  - **Ghiduri pentru scripturi**: README-uri specifice pentru fiecare script (BatchScan-README.md, README-Extract-Photos.md, etc.)
  - **Exemple și tutoriale**: EXEMPLU-UTILIZARE-Extract.md, QUICK-START-Extract.md, BatchScan-Examples.md
  - **Ghiduri de implementare**: GHID-IMPLEMENTARE.md, Script-Comparison.md
  - **Optimizări și soluții**: LISTA-OPTIMIZARI.md, OPTIMIZARI-MULTISCAN.md, SOLUTIE-EXTRAGERE-AUTOMAT.md
  - **Configurații hardware**: Samsung_M2070_Config.md, Quick-Start-Guide.md
  - **Rezumat și documentație**: REZUMAT-OPTIMIZARI.md, README-EXTRAGERE-AUTOMAT.md, README-ScanUtils.md
- **Agents.md**: Ghid detaliat pentru agenți AI
- **.github/**: Workflow-uri GitHub Actions pentru procesare automată

## Cerințe Sistem

- **Scanner**: Samsung M2070 (sau compatibil cu TWAIN/WIA/eSCL)
- **Software necesar**:
  - NAPS2 (scanare cu multiple drivere)
  - ImageMagick (procesare și optimizare imagini)
  - Tesseract OCR (extragere text din imagini)
  - Ghostscript (procesare PDF-uri)
- **Sistem de operare**: Windows 10/11
- **Drivere suportate**: TWAIN (USB), WIA (modern), eSCL (rețea)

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
# Verifică: Samsung M2070, NAPS2, ImageMagick, Tesseract, Ghostscript
```

### 2. Scanare Album

```powershell
# Scanare interactivă simplă (recomandat pentru începători)
.\Scripts\Scan-Simple.ps1

# Scanare în lot cu extragere automată
.\Scripts\MultiScan.ps1

# Scanare avansată cu configurare flexibilă
.\Scripts\Scan.ps1

# Rescanare poză individuală
.\Scripts\ReScan.ps1
```

### 3. Procesare Imagini și Conținut

```powershell
# Extragere automată fotografii din scanare multiplu
.\Scripts\Extract-Photos.ps1 -InputImage "scan_multiplu.png" -Optimize

# Sau cu Python + OpenCV pentru detecție precisă
python .\Scripts\extract_photos_cv.py scan_multiplu.png --visualize

# Autocrop și optimizare imagini
.\Scripts\Process-Images.ps1 -InputFolder "Album1\Familie_2020\Raw"

# OCR pentru extragere text
.\Scripts\OCR-Batch.ps1 -InputFolder "Album1\Familie_2020\Processed" -Language "eng+ron"

# Procesare PDF-uri
.\Scripts\Process-PDFs.ps1 -InputFolder "PDFs" -DPI 300 -Quality 100
```

**Ce face Process-Images.ps1:**

- ✅ Decupează automat zona cu poză din imaginea mare scanată
- ✅ Redimensionează la maximum 1920x1080 pixeli
- ✅ Optimizează calitate și dimensiune fișier
- ❌ NU elimină background-ul alb/cenușiu al hârtiei

**Ce face Extract-Photos.ps1:**

- ✅ **NOU!** Extrage automat fotografiile individuale dintr-o scanare cu multiple poze
- ✅ Detectează zonele cu fotografii folosind ImageMagick sau OpenCV
- ✅ Mod ghidat interactiv pentru layout-uri complexe (Grid, Orizontal, Vertical, Manual)
- ✅ Optimizare automată opțională
- ✅ Suport pentru continuare numerotare (StartNumber)

**Vezi**: `Scripts\README-Extract-Photos.md` pentru documentație completă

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

### Setări Scanner Optimizate (din scan_defaults.env)

**Configurație curentă:**

```json
{
  "Device": "Samsung M2070 Series",
  "Driver": "twain",
  "DPI": 600,
  "PageSize": "4.13x5.83in",
  "BitDepth": "color"
}
```

**Opțiuni disponibile:**

- **Drivere**: `twain` (USB), `wia` (modern), `escl` (rețea)
- **DPI**: 300 (rapid), 600 (optim), 1200 (înaltă calitate)
- **PageSize**: `a4`, `4x6in`, `4.13x5.83in`, `100x150mm` (personalizabil)
- **BitDepth**: `color`, `grayscale`, `bw` (alb-negru)

### Dimensiuni Suportate

Scanner-ul Samsung M2070W suportă dimensiuni personalizate:

- Format: `[lățime]x[înălțime]in` (inch) sau `[lățime]x[înălțime]mm` (milimetri)
- Exemplu: `"4x6in"` pentru poze 4x6 inch, `"100x150mm"` pentru poze 100x150mm

### Workflow Optimizat

1. **Alege dimensiunea potrivită** pentru pozele tale
2. **Setează în `scan_defaults.env`** dimensiunea dorită
3. **Scanează direct** doar zona necesară (fără scanare A4 completă)
4. **Salvează în `Album/RAW/`** imaginile optimizate
5. **Procesează cu `Process-Images.ps1`** pentru autocrop final
6. **Aplică OCR** cu `OCR-Batch.ps1` pentru extragere text

### OCR și Procesare Avansată

- **OCR**: Tesseract cu suport română + engleză (`eng+ron`)
- **PDF**: Ghostscript pentru optimizare și compresie
- **Batch processing**: Toate script-urile suportă procesare în lot
- **Backup automat**: ReScan.ps1 creează backup-uri înainte de rescanare

### Configurare Persistentă

- **scan_defaults.env**: Salvează automat ultima configurație folosită
- **Device detection**: Detectează automat Samsung M2070 Series
- **Multi-driver**: Suport pentru TWAIN, WIA și eSCL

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
