# Agents.md - Ghid pentru Agenți AI

## ### Scan.ps1

**Funcție:** Scanare avansată cu configurare flexibilă

- **Alegere driver:** TWAIN/WIA/eSCL pentru diferite tipuri de scanere
- **Configurare completă:** DPI, BitDepth, PageSize
- **Dimensiuni personalizate:** Suport pentru orice dimensiune (ex: "4x6in", "100x150mm")
- **Sistem ENV:** Persistența setărilor între sesiuni
- **Opțiuni avansate:** Continuare/Oprire/Rescanează poza curentă
- **Optimizare:** Scanare doar a zonei necesare, nu toată paginaroiectului

Acest proiect vizează digitalizarea și catalogarea pozelor dintr-un album foto. Obiectivul este crearea unei arhive digitale accesibile și bine organizate pentru păstrarea amintirilor.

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

#### Configurare Procesare pentru Eliminare Background

```bash
# ImageMagick pentru eliminare background gol
magick input.png -trim +repage -background white -alpha off output.png

# Optimizare pentru dimensiune
magick input.png -resize 1920x1080\> -quality 85 output.jpg
```

#### Post-procesare Imagini

- Eliminare background gol automat
- Optimizare pentru dimensiune și calitate
- Păstrare metadate originale (dacă există)
- Redenumire conform convențiilor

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

## Tratarea Erorilor Comuna

### Probleme Procesare Imagini

- **Background complex**: Folosește threshold manual
- **Culori similare**: Ajustează sensibilitatea
- **Margini neregulate**: Aplică smooth după eliminare

### Configurări Specifice

```yaml
ImageMagick_Config:
  Trim: true
  Background: white
  Alpha: off
  Resize: 1920x1080>
  Quality: 85
```

Acest ghid este actualizat periodic. Pentru sugestii de îmbunătățire, creați un issue în repository.
