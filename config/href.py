#!/usr/bin/env python3
import re
import xml.etree.ElementTree as ET
from pathlib import Path

DIRECTORY_PATH = "./tmp"

# Preserva eventuali prefissi namespace standard
ET.register_namespace('', 'http://www.w3.org/2000/svg')
ET.register_namespace('xlink', 'http://www.w3.org/1999/xlink')

def get_tag_name(elem):
    """Estrae il nome del tag rimuovendo l'eventuale namespace."""
    return elem.tag.split('}')[-1] if '}' in elem.tag else elem.tag

def get_attr_value(elem, attr_name):
    """Ottiene il valore di un attributo ignorando il prefisso del namespace (es. href vs xlink:href)."""
    for k, v in elem.attrib.items():
        clean_k = k.split('}')[-1] if '}' in k else k
        if clean_k == attr_name:
            return v
    return None

def process_svg_file(file_path: Path) -> bool:
    content = file_path.read_text(encoding="utf-8")

    try:
        root = ET.fromstring(content)
    except ET.ParseError as e:
        print(f"⚠️ Errore di sintassi XML in {file_path.name}: {e}")
        return False

    # Trova tutti gli elementi linearGradient indipendentemente dai namespace
    all_gradients = [elem for elem in root.iter() if get_tag_name(elem) == 'linearGradient']

    # Crea una mappa di tutti i gradienti presenti per ID
    grad_by_id = {}
    for elem in all_gradients:
        elem_id = get_attr_value(elem, 'id')
        if elem_id:
            grad_by_id[elem_id] = elem

    id_map = {}
    gradients_to_remove = []

    # Trova i gradienti sorgente con href
    for elem in all_gradients:
        elem_id = get_attr_value(elem, 'id')
        href = get_attr_value(elem, 'href')

        if elem_id and href:
            target_id = href.lstrip('#')
            id_map[elem_id] = target_id

            target_elem = grad_by_id.get(target_id)
            if target_elem is not None:
                # Trasferisce tutti gli attributi (x1, y1, x2, y2, gradientUnits ecc.) al target
                for k, v in elem.attrib.items():
                    clean_k = k.split('}')[-1] if '}' in k else k
                    if clean_k not in ('id', 'href'):
                        target_elem.set(k, v)

            gradients_to_remove.append(elem)

    if not id_map:
        return False

    # Rimuove i gradienti con href dall'albero XML
    for elem in gradients_to_remove:
        for parent in root.iter():
            if elem in list(parent):
                parent.remove(elem)
                break

    # Riconverte l'albero XML in stringa
    updated_content = ET.tostring(root, encoding='utf-8').decode('utf-8')

    # Preserva l'eventuale intestazione <?xml ... ?> originale
    if content.strip().startswith('<?xml'):
        header = content.split('?>')[0] + '?>\n'
        updated_content = header + updated_content

    # Aggiorna tutte le chiamate url(#old_id) nel codice dell'SVG
    for old_id, target_id in id_map.items():
        updated_content = re.sub(
            r'url\(#' + re.escape(old_id) + r'\)',
            f'url(#{target_id})',
            updated_content
        )

    file_path.write_text(updated_content, encoding="utf-8")
    return True

def process_svg_files(folder_path: str):
    target_dir = Path(folder_path)
    if not target_dir.exists():
        print(f"Errore: La cartella '{folder_path}' non esiste.")
        return

    svg_files = list(target_dir.glob("*.svg"))
    print(f"Trovati {len(svg_files)} file .svg nella cartella '{folder_path}'.")

    count = 0
    for svg_file in svg_files:
        if process_svg_file(svg_file):
            print(f"✓ Aggiornato {svg_file.name}")
            count += 1

    print(f"\nCompletato. Elaborati {count} file.")

if __name__ == "__main__":
    process_svg_files(DIRECTORY_PATH)
