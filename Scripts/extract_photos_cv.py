"""
extract_photos_cv.py - Extragere automată fotografii din scanare folosind OpenCV
Detectează automat fotografii individuale dintr-o imagine scanată și le extrage

Dependințe: pip install opencv-python numpy pillow
"""

import cv2
import numpy as np
import os
import sys
import argparse
from pathlib import Path


def detect_photo_regions(image_path, min_area=40000, fuzz_percentage=15):
    """
    Detectează regiunile cu fotografii în imaginea scanată
    
    Args:
        image_path: Calea către imaginea scanată
        min_area: Aria minimă a unei fotografii (în pixeli)
        fuzz_percentage: Toleranță pentru detectarea culorilor (0-100)
    
    Returns:
        Lista de regiuni (x, y, width, height) sortate
    """
    print(f"📖 Citesc imaginea: {image_path}")
    img = cv2.imread(image_path)
    
    if img is None:
        raise ValueError(f"Nu pot citi imaginea: {image_path}")
    
    height, width = img.shape[:2]
    print(f"✓ Dimensiuni imagine: {width}x{height} px")
    
    # Convertește la grayscale
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    
    # Aplică blur pentru a reduce zgomotul
    blurred = cv2.GaussianBlur(gray, (5, 5), 0)
    
    # Threshold adaptiv pentru a detecta zonele întunecate (fotografiile)
    # Fotografiile sunt de obicei mai întunecate decât background-ul alb
    thresh = cv2.adaptiveThreshold(
        blurred, 255, 
        cv2.ADAPTIVE_THRESH_GAUSSIAN_C, 
        cv2.THRESH_BINARY_INV, 
        11, 2
    )
    
    # Morphological operations pentru a curăța zgomotul
    kernel = np.ones((5, 5), np.uint8)
    morph = cv2.morphologyEx(thresh, cv2.MORPH_CLOSE, kernel, iterations=2)
    morph = cv2.morphologyEx(morph, cv2.MORPH_OPEN, kernel, iterations=1)
    
    # Găsește contururi
    print("🔍 Detectez contururi în imagine...")
    contours, _ = cv2.findContours(morph, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    
    print(f"✓ Găsite {len(contours)} contururi")
    
    # Filtrează și sortează contururile
    regions = []
    for i, contour in enumerate(contours):
        area = cv2.contourArea(contour)
        
        if area < min_area:
            continue
        
        # Obține dreptunghiul înconjurător
        x, y, w, h = cv2.boundingRect(contour)
        
        # Filtrare suplimentară: aspect ratio rezonabil pentru fotografii
        aspect_ratio = float(w) / h
        if aspect_ratio < 0.1 or aspect_ratio > 10:
            continue
        
        regions.append({
            'x': x,
            'y': y,
            'width': w,
            'height': h,
            'area': area
        })
    
    # Sortează regiunile de sus în jos, stânga-dreapta
    regions.sort(key=lambda r: (r['y'], r['x']))
    
    print(f"✓ Găsite {len(regions)} fotografii potențiale")
    
    return regions, img


def extract_photo(image, region, output_path, padding=10, optimize=True):
    """
    Extrage o fotografie dintr-o regiune și o salvează
    
    Args:
        image: Imaginea OpenCV (numpy array)
        region: Dicționar cu coordonatele regiunii
        output_path: Calea unde se salvează fotografia
        padding: Pixeli de padding în jurul fotografiei
        optimize: Dacă se aplică optimizări
    
    Returns:
        True dacă extragerea a reușit
    """
    x = max(0, region['x'] - padding)
    y = max(0, region['y'] - padding)
    x2 = min(image.shape[1], region['x'] + region['width'] + padding)
    y2 = min(image.shape[0], region['y'] + region['height'] + padding)
    
    # Crop regiunea
    photo = image[y:y2, x:x2]
    
    # Salvează imaginea
    if optimize:
        # Folosește compresie PNG optimizată
        cv2.imwrite(output_path, photo, [cv2.IMWRITE_PNG_COMPRESSION, 9])
    else:
        cv2.imwrite(output_path, photo)
    
    return os.path.exists(output_path)


def visualize_detection(image, regions, output_path=None):
    """
    Creează o vizualizare a fotografiilor detectate
    
    Args:
        image: Imaginea OpenCV
        regions: Lista de regiuni detectate
        output_path: Calea unde se salvează vizualizarea (opțional)
    """
    vis_image = image.copy()
    
    for i, region in enumerate(regions):
        x, y, w, h = region['x'], region['y'], region['width'], region['height']
        
        # Desenează dreptunghi verde în jurul fotografiei
        cv2.rectangle(vis_image, (x, y), (x + w, y + h), (0, 255, 0), 3)
        
        # Adaugă numărul fotografiei
        cv2.putText(
            vis_image, 
            f"#{i+1}", 
            (x + 10, y + 30), 
            cv2.FONT_HERSHEY_SIMPLEX, 
            1, 
            (0, 255, 0), 
            2
        )
    
    if output_path:
        cv2.imwrite(output_path, vis_image)
        print(f"✓ Vizualizare salvată: {output_path}")
    
    return vis_image


def main():
    parser = argparse.ArgumentParser(
        description="Extrage automat fotografii individuale din scanare"
    )
    parser.add_argument(
        "input_image", 
        help="Calea către imaginea scanată"
    )
    parser.add_argument(
        "-o", "--output", 
        help="Folderul pentru fotografii extrase (default: Extracted/)",
        default=None
    )
    parser.add_argument(
        "-n", "--album-name", 
        help="Numele albumului pentru nume fișiere",
        default=None
    )
    parser.add_argument(
        "-s", "--start-number", 
        type=int,
        help="Numărul de la care să înceapă numerotarea (default: 1)",
        default=1
    )
    parser.add_argument(
        "-m", "--min-area", 
        type=int,
        help="Aria minimă a unei fotografii în pixeli (default: 40000)",
        default=40000
    )
    parser.add_argument(
        "-p", "--padding", 
        type=int,
        help="Padding în jurul fotografiei în pixeli (default: 10)",
        default=10
    )
    parser.add_argument(
        "-v", "--visualize", 
        action="store_true",
        help="Salvează o vizualizare a fotografiilor detectate"
    )
    parser.add_argument(
        "--no-optimize", 
        action="store_true",
        help="Nu optimiza imaginile PNG"
    )
    
    args = parser.parse_args()
    
    # Validare input
    if not os.path.exists(args.input_image):
        print(f"❌ Fișierul nu există: {args.input_image}")
        return 1
    
    # Configurare output folder
    if args.output is None:
        input_dir = Path(args.input_image).parent
        args.output = input_dir / "Extracted"
    
    output_dir = Path(args.output)
    output_dir.mkdir(parents=True, exist_ok=True)
    
    # Configurare nume album
    if args.album_name is None:
        args.album_name = Path(args.input_image).stem
    
    print("╔═══════════════════════════════════════════════════════╗")
    print("║   EXTRAGERE AUTOMATĂ FOTOGRAFII - OpenCV/Python      ║")
    print("╚═══════════════════════════════════════════════════════╝")
    print()
    print(f"Input: {args.input_image}")
    print(f"Output: {output_dir}")
    print(f"Album: {args.album_name}")
    print(f"Start număr: {args.start_number}")
    print()
    
    try:
        # Detectează fotografiile
        regions, image = detect_photo_regions(
            args.input_image, 
            min_area=args.min_area
        )
        
        if len(regions) == 0:
            print("⚠️  Nu am detectat fotografii în imagine!")
            print("   Încearcă să ajustezi parametrul --min-area")
            return 1
        
        # Vizualizare opțională
        if args.visualize:
            vis_path = output_dir / f"{args.album_name}_detection.png"
            visualize_detection(image, regions, str(vis_path))
        
        # Extrage fotografiile
        print()
        print("📸 Extrag fotografiile...")
        photo_num = args.start_number
        extracted = 0
        
        for i, region in enumerate(regions):
            output_file = output_dir / f"{args.album_name}_p{photo_num:03d}.png"
            
            print(f"  [{i+1}/{len(regions)}] Extrag poză {photo_num} "
                  f"({region['width']}x{region['height']} px)...", end=" ")
            
            success = extract_photo(
                image, 
                region, 
                str(output_file),
                padding=args.padding,
                optimize=not args.no_optimize
            )
            
            if success:
                size_mb = os.path.getsize(output_file) / (1024 * 1024)
                print(f"✓ {size_mb:.2f} MB")
                extracted += 1
                photo_num += 1
            else:
                print("❌ Eșec")
        
        print()
        print("╔═══════════════════════════════════════════════════════╗")
        print("║              EXTRAGERE COMPLETĂ                       ║")
        print("╚═══════════════════════════════════════════════════════╝")
        print()
        print(f"✓ Extrase {extracted} fotografii din {len(regions)} detectate")
        print(f"✓ Salvate în: {output_dir}")
        print()
        print("Toate pozele au fost extrase cu succes! 📸")
        
        return 0
        
    except Exception as e:
        print(f"❌ Eroare: {e}")
        import traceback
        traceback.print_exc()
        return 1


if __name__ == "__main__":
    sys.exit(main())
