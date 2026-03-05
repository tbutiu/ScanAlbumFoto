# Agents.md - Ghid pentru Agenți AI

Acest proiect vizează digitalizarea și catalogarea pozelor dintr-un album foto cu un set complet de script-uri PowerShell pentru automatizare. Obiectivul este crearea unei arhive digitale accesibile și bine organizate pentru păstrarea amintirilor.

## 📚 Documentație și Resurse

**Documentația detaliată se găsește în folderul `Docs/`:**

- **Ghiduri pentru scripturi**: README-uri specifice pentru fiecare script (BatchScan-README.md, README-Extract-Photos.md, etc.)
- **Exemple practice**: EXEMPLU-UTILIZARE-Extract.md, QUICK-START-Extract.md, BatchScan-Examples.md
- **Ghiduri de implementare**: GHID-IMPLEMENTARE.md, Script-Comparison.md
- **Optimizări și soluții**: LISTA-OPTIMIZARI.md, OPTIMIZARI-MULTISCAN.md, SOLUTIE-EXTRAGERE-AUTOMAT.md
- **Configurații hardware**: Samsung_M2070_Config.md, Quick-Start-Guide.md
- **Rezumat și documentație**: REZUMAT-OPTIMIZARI.md, README-EXTRAGERE-AUTOMAT.md, README-ScanUtils.md

**Pentru informații rapide, consultați:**

- `README.md` în rădăcină pentru prezentare generală
- Acest fișier (`Agents.md`) pentru ghid detaliat pentru agenți AI

## Prezentare Generală Script-uri

Proiectul conține **11 script-uri PowerShell și Python** specializate pentru diferite aspecte ale digitalizării:

### Script-uri de Scanare

- **Scan-Simple.ps1**: Scanare interactivă optimizată (300 DPI + compresie)
- **Scan.ps1**: Scanare avansată cu configurare flexibilă (TWAIN/WIA/eSCL)
- **MultiScan.ps1**: Scanare în lot cu extragere automată (versiune optimizată disponibilă)
- **ReScan.ps1**: Rescanare poze individuale cu backup automat

### Script-uri de Procesare

- **Extract-Photos.ps1**: **NOU!** Extragere automată fotografii individuale din scanare multiplu (PowerShell + ImageMagick)
- **extract_photos_cv.py**: **NOU!** Extragere automată cu detecție precisă (Python + OpenCV)
- **Process-Images.ps1**: Autocrop și optimizare imagini (fără eliminare background)
- **OCR-Batch.ps1**: Extragere text cu Tesseract OCR
- **Process-PDFs.ps1**: Optimizare și compresie PDF-uri

### Script-uri de Administrare și Module

- **Setup-System.ps1**: Verificare și configurare sistem completă
- **ScanUtils.psm1**: Modul PowerShell cu funcții reutilizabile pentru scanare
- **scan_defaults.env**: Fișier de configurație persistentă (JSON)

## Context și Domeniu

### Tipuri de Conținut

- **Poze de familie** - evenimente familiale, sărbători
- **Poze de evenimente** - nunți, botezuri, aniversări
- **Poze de vacanță** - călătorii, concedii
- **Poze diverse** - portrete, peisaje, obiecte

### Categorii de Clasificare

- **Familie**: membrii familiei, generații diferite
- **Evenimente**: sărbători, ceremonii, petreceri
- **Vacanțe**: călătorii, locuri vizitate
- **Portrete**: fotografii individuale sau de grup
- **Peisaje**: natură, orașe, arhitectură

## Script-uri și Automatizare

### Setup-System.ps1

**Funcție:** Verificare sistem și tool-uri

- Verifică instalarea NAPS2, ImageMagick
- Detectează scanner Samsung M2070
- Oferă instrucțiuni pentru instalări lipsă

### ScanUtils.psm1 (NOU - Modul Reutilizabil)

**Funcție:** Modul PowerShell cu funcții comune pentru toate script-urile

- **11 funcții reutilizabile**: Get-ScanDefaults, Save-ScanDefaults, Select-ScanDriver, etc.
- **Eliminare cod duplicat**: -300 linii din script-uri multiple
- **Performanță îmbunătățită**: Procesare paralelă, cache informații imagini
- **Testabil**: Funcții izolate ușor de testat

**Funcții disponibile:**

```powershell
Get-ScanDefaults        # Încarcă setări din ENV
Save-ScanDefaults       # Salvează setări în ENV
Get-Naps2Path           # Verifică NAPS2
Select-ScanDriver       # Alegere driver interactivă
Select-ScanDevice       # Alegere dispozitiv interactivă
Get-ScanSettings        # Configurare setări scanare
Optimize-PngImage       # Optimizare PNG cu compresie
Get-ImageInfo           # Extrage dimensiuni imagine
New-AlbumStructure      # Creează structură foldere
Get-LastPhotoNumber     # Detectează ultima poză
Show-ScanProgress       # Progress bar pentru operații lungi
```

### Scan-Simple.ps1

**Funcție:** Scanare interactivă optimizată

- Scanare la 300 DPI (echilibru calitate/dimensiune)
- Compresie automată PNG după fiecare poză
- Continuare inteligentă pentru albume existente
- Interfață ghidată în limba română

### Scan.ps1

**Funcție:** Scanare avansată cu configurare flexibilă

- **Alegere driver:** TWAIN/WIA/eSCL pentru diferite tipuri de scanere
- **Configurare completă:** DPI, BitDepth, PageSize
- **Sistem ENV:** Persistența setărilor între sesiuni
- **Opțiuni avansate:** Continuare/Oprire/Rescanează poza curentă
- **Backup automat** pentru siguranță

### ReScan.ps1

**Funcție:** Rescanează poze individuale

- Selectare album și poză din liste interactive
- Încarcă setări automat din ENV file
- Backup automat al pozei originale
- Restaurare backup la eroare
- Suport pentru toate driverele (TWAIN/WIA/eSCL)

### Process-Images.ps1

**Funcție:** Procesare imagini pentru eliminare background

- Eliminare automată a background-ului gol
- Optimizare dimensiune și calitate
- Păstrare aspect original

## Instrucțiuni pentru Agenți AI

### 1. Analiză și Clasificare Conținut

Când procesezi o poză scanată:

```yaml
Criterii_Analiza:
  - Tip_Poza: [familie, eveniment, vacanta, portret, peisaj]
  - Subiect: [oameni, natura, obiecte, arhitectura]
  - Calitate: [excelenta, buna, medie, slaba]
  - Data_Estimata: [an, luna, daca se poate identifica]
```

### 2. Extragere Metadata

Pentru fiecare album, extrage și structurează:

```json
{
  "metadata": {
    "titlu": "Numele albumului",
    "descriere": "Descriere album",
    "an": 2020,
    "numar_poze": 50,
    "tip_album": "familie",
    "locatie": "acasă/vacanta/etc",
    "persoane": ["lista persoane identificate"],
    "evenimente": ["lista evenimente"]
  }
}
```

### 3. Procesare Imagini

#### Configurare Procesare pentru AUTOCROP (NU eliminare background alb)

```bash
# ImageMagick pentru autocrop - decupează zona cu conținut
magick input.png -trim +repage output.png

# Redimensionare la maximum 1920x1080
magick input.png -resize 1920x1080\> output.png

# Optimizare calitate PNG
magick input.png -quality 85 -strip output.png
```

#### Post-procesare Imagini cu Process-Images.ps1

- **AUTOCROP**: Decupează automat zona cu conținut din scanare mare (trim)
- **Redimensionare**: Maximum 1920x1080 pixeli pentru optimizare
- **Compresie**: PNG la 85-100% calitate configurabilă
- **⚠️ CLARIFICARE**: Process-Images.ps1 face AUTOCROP (decupare), NU eliminare background alb
- **Pentru eliminare background alb complet**: Folosește Photoshop/GIMP/Remove.bg sau AI tools

#### OCR și Extragere Text

```bash
# Tesseract OCR pentru română + engleză
tesseract input.png output -l eng+ron --psm 6

# Batch OCR cu OCR-Batch.ps1
.\Scripts\OCR-Batch.ps1 -InputFolder "Album1\Familie\Processed" -Language "eng+ron"
```

### 4. Structurare Conținut

Pentru fiecare poză procesată:

```markdown
## Poza {numărul_poza}

### Tip Conținut

- [ ] Familie
- [ ] Eveniment
- [ ] Vacanță
- [ ] Portret
- [ ] Peisaj

### Detalii

- Subiect: [descriere]
- Persoane: [lista]
- Locație: [dacă se cunoaște]
- Data estimată: [an/lună]

### Procesare Aplicată

- Background eliminat: [da/nu]
- Optimizare: [da/nu]
- Dimensiune finală: [WxH]

### Calitate Estimată

[1-10, cu justificare]
```

### 5. Control Calitate

#### Verificări Automate

- Rezoluție minimă: 300 DPI pentru poze
- Format fișiere: PNG pentru arhivare
- Dimensiune maximă: 5MB per poză
- Eliminare background: verificare automată

#### Verificări Manuale

- Orientare corectă a pozelor
- Eliminarea background-ului reușită
- Calitatea imaginii după procesare
- Consistența numirii fișierelor

### 6. Prompt Templates pentru Agenți

#### Template Analiza Generală

```
Analizează această poză scanată și furnizează:

1. CLASIFICARE:
   - Tipul pozei (familie/eveniment/vacanță/etc)
   - Subiectul principal
   - Calitatea imaginii

2. DETALII:
   - Persoane identificate
   - Locație (dacă se vede)
   - Data estimată

3. PROCESARE:
   - Necesită eliminare background
   - Optimizare necesară
   - Sugestii pentru îmbunătățire

Format de răspuns: JSON structurat conform schemei definite.
```

#### Template Procesare Imagini

```
Procesează această imagine scanată:

1. ELIMINARE BACKGROUND:
   - Detectează zonele cu background gol
   - Aplică eliminare automată
   - Verifică rezultatul

2. OPTIMIZARE:
   - Redimensionează dacă e prea mare
   - Optimizează calitatea
   - Păstrează aspectul

3. METADATA:
   - Nume fișier final
   - Dimensiune optimizată
   - Calitate rezultată

Returnează imaginea procesată și metadata în format JSON.
```

### 7. Integrare cu Tools

#### ImageMagick Scripts

```bash
# Procesare batch pentru un album
find Album1/ -name "*.png" -exec magick {} -trim +repage -background white -alpha off processed/{} \;

# Optimizare pentru web
magick Album1/*.png -resize 1920x1080\> -quality 85 optimized/%03d.jpg
```

#### Python Automation

```python
import os
from PIL import Image
from rembg import remove

def process_photo(image_path):
    """Procesează o poză și elimină background-ul"""

    # Încarcă imaginea
    input_image = Image.open(image_path)

    # Elimină background
    output_image = remove(input_image)

    # Optimizează
    output_image = output_image.resize((1920, 1080), Image.LANCZOS)

    # Salvează
    output_path = image_path.replace('.png', '_processed.png')
    output_image.save(output_path, 'PNG', optimize=True)

    return {
        'original_size': os.path.getsize(image_path),
        'processed_size': os.path.getsize(output_path),
        'dimensions': output_image.size
    }
```

## Best Practices pentru Agenți

1. **Consistență**: Folosește aceleași criterii pentru toate pozele
2. **Acuratețe**: Verifică dublu identificările de persoane/locații
3. **Completitudine**: Nu omite metadata importante
4. **Standardizare**: Respectă formatele JSON/YAML definite
5. **Contextualizare**: Ține cont de contextul albumului
6. **Modularitate**: Folosește `ScanUtils.psm1` pentru funcții comune (NEW!)
7. **Performanță**: Procesare paralelă când este posibil (NEW!)

## Tratarea Erorilor Comuna

### Probleme Procesare Imagini

- **Background complex**: Folosește threshold manual
- **Culori similare**: Ajustează sensibilitatea
- **Margini neregulate**: Aplică smooth după eliminare

### Configurări Specifice

#### scan_defaults.env - Configurare Persistentă

```json
{
  "LastUsed": "2025-09-29 23:52:43",
  "Device": "Samsung M2070 Series",
  "BitDepth": "color",
  "PageSize": "4.13x5.83in",
  "DPI": 300,
  "Driver": "twain"
}
```

#### ImageMagick_Config pentru Process-Images.ps1

```yaml
Autocrop_Config:
  Trim: true # Decupare automată zonă conținut
  MaxWidth: 1920 # Redimensionare lățime maximă
  MaxHeight: 1080 # Redimensionare înălțime maximă
  Quality: 100 # Calitate PNG (85-100)
  Strip: true # Eliminare metadata EXIF
```

#### OCR_Config pentru OCR-Batch.ps1

```yaml
Tesseract_Config:
  Language: "eng+ron" # Engleză + Română
  PSM: 6 # Page Segmentation Mode
  Output: ["txt", "pdf"] # Formate output
```

#### PDF_Config pentru Process-PDFs.ps1

```yaml
Ghostscript_Config:
  Quality: 100 # Calitate compresie
  DPI: 300 # Rezoluție imagini
  Settings: "/ebook" # Profil optimizare
```

## Workflow Complet pentru Agenți AI

### 1. Inițializare Proiect

```powershell
.\Scripts\Setup-System.ps1  # Verificare sistem complet
```

### 2. Scanare (Alegere script pe baza nevoilor)

```powershell
# Pentru începători sau albume mici
.\Scripts\Scan-Simple.ps1

# Pentru scanare în lot
.\Scripts\MultiScan.ps1

# Pentru configurare avansată
.\Scripts\Scan.ps1

# Pentru rescanare poză specifică
.\Scripts\ReScan.ps1
```

### 3. Procesare Completă

```powershell
# NOU! Extragere automată fotografii din scanare multiplu
.\Scripts\Extract-Photos.ps1 `
    -InputImage "Album1\scan_multiplu.png" `
    -AlbumName "Familie" `
    -Optimize

# Sau cu Python + OpenCV pentru detecție precisă
python .\Scripts\extract_photos_cv.py `
    Album1\scan_multiplu.png `
    -n Familie `
    --visualize

# Autocrop și optimizare
.\Scripts\Process-Images.ps1 -InputFolder "Album1\Familie\Raw"

# OCR pentru extragere text
.\Scripts\OCR-Batch.ps1 -InputFolder "Album1\Familie\Processed"

# Procesare PDF-uri (dacă este cazul)
.\Scripts\Process-PDFs.ps1 -InputFolder "PDFs"
```

Acest ghid este actualizat periodic. Pentru sugestii de îmbunătățire, creați un issue în repository.
