# Lansia Medication AI — standalone prototype

**Prototype, not a medical device.** Nothing in this package authorizes medication changes. No clinical drug–drug interaction evidence is bundled. Missing DDI data MUST NOT be interpreted as safety.

## Linux quickstart

Run inside this folder (can be copied into your existing project):

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
python scripts/build_db.py
python -m pip install pytest
python -m pytest -q
uvicorn medai.api:app --reload
```

Visit http://127.0.0.1:8000/docs . For image OCR, run `python -m pip install easyocr` in your existing GPU-enabled PyTorch environment. `easyocr` is optional for database-only and OCR-text testing. If your existing venv already works with PyTorch CUDA, **reuse that venv rather than creating a new one**.

```bash
curl -s http://127.0.0.1:8000/health
curl -s -X POST http://127.0.0.1:8000/ai/recognize-from-text -H 'Content-Type: application/json' -d '{"blocks":[{"text":"PARACETAMOL","confidence":0.99}]}'
curl -s -F 'file=@data/test_images/paracetamol.png' http://127.0.0.1:8000/ai/recognize
```

## Endpoints

- `POST /ai/recognize` — upload a photo; OCR + *candidate*, never confirmed identity
- `POST /ai/recognize-from-text` — test matcher without OCR weights
- `GET /ai/drugs/{drug_id}/side-effects?limit=20` — SIDER PT terms; not personalized risk
- `POST /ai/check-interactions` — `{"drug_ids":["...","..."]}`; empty DDI registry returns `insufficient_data`
- `GET /health` — health check

Backend stack can be anything (Next.js, Node, Django, Flutter etc.), because the AI service accepts HTTP JSON and multipart files.

## Data

- `data/raw`: original SIDER source files used with their original identifiers.
- `data/processed/drug_knowledge.db`: created by build script.
- `data/reference/drug_brands.csv`: product rows are **unverified** placeholders until the team checks the exact formulation/variant, stores a precise trustworthy `source_url`, and switches `verified` to `True` for **every** ingredient row in that product. Never bulk-verify.
- `data/reference/ddi_curated.csv`: intentionally empty. Only populate after clinical/pharmacist validation and traceable source attribution. An absent pair is unknown, not negative/safe.

## Known limits and next steps

1. OCR/normalization is an engineering baseline. Exact ingredient matching is deliberately conservative; fuzzy suggestions must not be auto-accepted.
2. `detect_product` matches simple explicit variant names only. Many real packs do not print “regular”; these remain ambiguous and require manual choice.
3. Label/side-effect names are English SIDER 2015 terms and not a substitute for current locally applicable drug labeling.
4. A user must confirm the specific formulation and ingredients before safety information is used. Design a separate server-side confirmation workflow in the backend; the `needs_confirmation` flag is not confirmation itself.
5. AI explanation layer: implement later with curated Indonesian phrase templates; an LLM must not invent interaction severity or drug instructions.
6. For the hackathon video, distinguish working OCR from curated lookup, and disclose demo limits.

## Integration contract

Ask backend dev to first call `/ai/recognize`, show candidates (not certainty), ask the user to confirm exact product/ingredients, store **confirmed IDs** in their own database, then query `/ai/drugs/{drug_id}/side-effects` and `/ai/check-interactions`. The latter responds `insufficient_data` until reference DDI pairs are actually validated and added.

- `POST /ai/explain` — deterministic Indonesian-language presentation of source-backed information, not an LLM; accepts `{"drug_id":"CID...", "other_drug_ids":["CID..."]}`. The medical terms remain in their source language until translations are professionally reviewed.
