from pathlib import Path
import sqlite3
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
OUT = ROOT / "data" / "processed" / "drug_knowledge.db"


def build():
    names = pd.read_csv(RAW / 'drug_names.tsv', sep='\t', header=None, names=['drug_id','drug_name'], dtype=str)
    atc = pd.read_csv(RAW / 'drug_atc.tsv', sep='\t', header=None, names=['drug_id','atc_code'], dtype=str)
    se = pd.read_csv(RAW / 'meddra_all_se.tsv', sep='\t', header=None,
                     names=['stitch_flat','stitch_stereo','umls_label','meddra_type','umls_meddra','side_effect'], dtype=str)
    names = names.dropna().copy()
    names['drug_name'] = names['drug_name'].str.strip()
    names['drug_id'] = names['drug_id'].str.strip()
    names['normalized_name'] = names['drug_name'].str.casefold().str.replace(r'\s+',' ',regex=True).str.strip()
    assert not names.duplicated('drug_id').any(), 'Duplicate drug IDs require inspection'
    atc = atc.dropna().drop_duplicates().copy()
    atc = atc[atc.drug_id.isin(names.drug_id)]
    pt = se[se.meddra_type == 'PT'][['stitch_flat','umls_meddra','side_effect']].copy()
    pt.columns = ['drug_id','meddra_id','side_effect_name']
    pt = pt.dropna()
    pt = pt[pt.drug_id.isin(names.drug_id)]
    pt['side_effect_name'] = pt['side_effect_name'].str.strip()
    conflicts = pt.groupby(['drug_id','meddra_id']).side_effect_name.nunique()
    if (conflicts > 1).any():
        raise ValueError('Conflicting MedDRA labels for the same code; review first')
    pt = pt.drop_duplicates(['drug_id','meddra_id'])
    OUT.parent.mkdir(parents=True, exist_ok=True)
    with sqlite3.connect(OUT) as conn:
        names.to_sql('drugs', conn, if_exists='replace', index=False)
        atc.to_sql('drug_atc', conn, if_exists='replace', index=False)
        pt.to_sql('side_effects', conn, if_exists='replace', index=False)
        conn.executescript('''
        CREATE UNIQUE INDEX IF NOT EXISTS drugs_id ON drugs(drug_id);
        CREATE INDEX IF NOT EXISTS drugs_name ON drugs(normalized_name);
        CREATE INDEX IF NOT EXISTS se_drug ON side_effects(drug_id);
        CREATE INDEX IF NOT EXISTS atc_drug ON drug_atc(drug_id);
        ''')
    print('Database:', OUT)
    print('Drugs:', len(names), 'ATC:', len(atc), 'PT drug-effect pairs:', len(pt))


if __name__ == '__main__':
    build()
