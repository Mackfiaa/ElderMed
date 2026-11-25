import csv
import re
import sqlite3
from pathlib import Path
from typing import Any
from rapidfuzz import fuzz, process

ROOT = Path(__file__).resolve().parents[1]
DB = ROOT / 'data/processed/drug_knowledge.db'
BRANDS = ROOT / 'data/reference/drug_brands.csv'
DDI = ROOT / 'data/reference/ddi_curated.csv'


def norm(text: str) -> str:
    return re.sub(r'\s+', ' ', re.sub(r'[^a-z0-9\s-]', ' ', str(text).casefold())).strip()


def db_open():
    if not DB.is_file():
        raise FileNotFoundError(f'Run python scripts/build_db.py first: {DB}')
    return sqlite3.connect(f'file:{DB}?mode=ro', uri=True)


def drugs():
    with db_open() as con:
        rows = con.execute('SELECT drug_id, drug_name, normalized_name FROM drugs').fetchall()
    return [{'drug_id': x, 'drug_name': y, 'normalized_name': z} for x,y,z in rows]


# Clinical synonyms should be sourced and manually reviewed before expanding.
ALIAS = {'paracetamol': 'acetaminophen'}


def match_name(name: str):
    target = norm(name)
    by_name = {}
    for row in drugs():
        by_name.setdefault(norm(row['normalized_name']), []).append(row)
    alias_target = ALIAS.get(target, target)
    if alias_target in by_name:
        return [{'drug_id': r['drug_id'], 'drug_name': r['drug_name'], 'method': 'alias' if alias_target != target else 'exact'} for r in by_name[alias_target]]
    return []


def suggest_fuzzy(name: str, limit: int = 3):
    """Textual suggestions only; these must NOT enter safety lookup without manual verification."""
    candidates = {norm(r['normalized_name']): r for r in drugs()}
    out = process.extract(norm(name), list(candidates), scorer=fuzz.ratio, limit=limit)
    return [{'drug_id': candidates[k]['drug_id'], 'drug_name': candidates[k]['drug_name'], 'score': round(float(score),2)} for k,score,_ in out]


def products():
    """Only manually verified product records can expose ingredients.
    Status is row-level, and all rows for a product must be verified.
    """
    result = {}
    if not BRANDS.exists():
        return []
    with BRANDS.open(newline='', encoding='utf8') as f:
        for row in csv.DictReader(f):
            brand, variant = norm(row['brand']), norm(row['variant'])
            k = (brand, variant)
            if not brand or not variant:
                continue
            p = result.setdefault(k, {'brand':brand,'variant':variant,'ingredients':[], 'verified':True})
            verified = norm(row.get('verified','')) == 'true' and bool(row.get('source_url','').strip())
            p['verified'] = p['verified'] and verified
            match = match_name(row['ingredient_name'])
            if len(match) != 1:
                p['verified'] = False
            else:
                p['ingredients'].append({'drug_id':match[0]['drug_id'], 'name':match[0]['drug_name'], 'strength_mg':row.get('strength_mg')})
    return list(result.values())


def identify(blocks: list[dict[str,Any]]):
    """Candidate identification only. Never return a confirmed drug."""
    lines = [norm(x['text']) for x in blocks if float(x.get('confidence',0)) >= 0.5]
    text = ' '.join(lines)
    catalog = products()
    brands = sorted({p['brand'] for p in catalog if re.search(r'(?<![a-z0-9])'+re.escape(p['brand'])+r'(?![a-z0-9])',text)})
    if len(brands) > 1:
        return {'status':'ambiguous','recognition_type':'multiple_brands','brands':brands,'requires_confirmation':True}
    if brands:
        brand = brands[0]
        subset = [p for p in catalog if p['brand']==brand]
        # The word "regular" is not inferred by absence of "extra".
        variants = [p for p in subset if re.search(r'(?<![a-z0-9])'+re.escape(p['variant'])+r'(?![a-z0-9])', text)]
        if len(variants)==1 and variants[0]['verified']:
            return {'status':'needs_confirmation','recognition_type':'brand_candidate', 'brand':brand, 'variant':variants[0]['variant'], 'ingredients':variants[0]['ingredients'], 'requires_confirmation':True}
        return {'status':'ambiguous', 'recognition_type':'brand', 'brand':brand, 'possible_variants':[p['variant'] for p in subset], 'requires_confirmation':True}
    # Known brand not yet cataloged: do not treat isolated ingredient as full product.
    for brand in ['decolgen','promag']:
        if re.search(r'(?<![a-z0-9])'+re.escape(brand)+r'(?![a-z0-9])', text):
            return {'status':'needs_manual_review','recognition_type':'unverified_brand','brand':brand,'requires_confirmation':True}
    # Conservative generic: only standalone OCR segments, possibly followed by a dose.
    candidates = []
    for line in lines:
        candidate_line = re.sub(r'\s+\d+(?:[.,]\d+)?\s*(?:mg|mcg|g|ml)\b.*$', '', line).strip()
        for match in match_name(candidate_line):
            if match['drug_id'] not in {c['drug_id'] for c in candidates}:
                candidates.append(match)
    if candidates:
        return {'status':'needs_confirmation','recognition_type':'generic_candidate','candidates':candidates,'requires_confirmation':True, 'note':'Generic candidate does not establish complete product composition.'}
    return {'status':'not_found','recognition_type':None,'requires_confirmation':True}


def side_effect_lookup(drug_id: str, limit: int=20):
    with db_open() as con:
        name = con.execute('SELECT drug_name FROM drugs WHERE drug_id=?',(drug_id,)).fetchone()
        if not name: return None
        total = con.execute('SELECT COUNT(*) FROM side_effects WHERE drug_id=?',(drug_id,)).fetchone()[0]
        effects = con.execute('SELECT meddra_id, side_effect_name FROM side_effects WHERE drug_id=? ORDER BY side_effect_name LIMIT ?', (drug_id,limit)).fetchall()
    return {'drug_id':drug_id, 'drug_name':name[0], 'source':'SIDER 4.1 (2015), MedDRA PT', 'total_listed_terms':total, 'returned_terms':len(effects), 'side_effects':[{'meddra_id':i,'term':t} for i,t in effects], 'disclaimer':'Listed terms are not incidence rates or personalized risk estimates.'}


def ddi_lookup(drug_ids: list[str]):
    """Curated interaction pairs ONLY; absence of evidence is NOT evidence of safety."""
    unique = list(dict.fromkeys(drug_ids))
    known = {r['drug_id'] for r in drugs()}
    invalid = [x for x in unique if x not in known]
    if invalid: return {'status':'invalid_drug_ids','invalid_ids':invalid}
    entries = {}
    if DDI.exists():
        with DDI.open(newline='',encoding='utf8') as f:
            for r in csv.DictReader(f):
                if not all([r.get('drug_a'),r.get('drug_b'),r.get('description'),r.get('source_url'),r.get('verified_by')]):
                    continue
                pair = tuple(sorted((r['drug_a'].strip(),r['drug_b'].strip())))
                if pair[0] == pair[1] or pair[0] not in known or pair[1] not in known: continue
                entries[pair] = {'drug_a':pair[0], 'drug_b':pair[1], 'description':r['description'], 'source_url':r['source_url'], 'severity':r.get('severity','unspecified'), 'verified_by':r['verified_by']}
    found, unknown = [], []
    for i,a in enumerate(unique):
        for b in unique[i+1:]:
            pair = tuple(sorted((a,b)))
            if pair in entries: found.append(entries[pair])
            else: unknown.append({'drug_a':pair[0],'drug_b':pair[1], 'status':'not_evaluated_in_available_reference'})
    return {'status':'review_required' if found else 'insufficient_data','documented_interactions':found,'unassessed_pairs':unknown, 'warning':'Tidak ditemukan dalam data BUKAN berarti kombinasi obat aman. Jangan menghentikan obat tanpa konsultasi tenaga kesehatan.'}
