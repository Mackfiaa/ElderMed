from fastapi import FastAPI, UploadFile, File, HTTPException
from pydantic import BaseModel, Field
from .catalog import identify, side_effect_lookup, ddi_lookup
from .ocr import image_to_blocks

app = FastAPI(title='Lansia Medication AI - Prototype', version='0.1.0', description='Demonstration only. Not clinical guidance.')

class InteractionRequest(BaseModel):
    drug_ids: list[str] = Field(min_length=2, max_length=20)

class OCRBlocksRequest(BaseModel):
    blocks: list[dict]

@app.get('/health')
def health():
    return {'status':'ok','service':'medication-ai-prototype'}

@app.post('/ai/recognize')
async def recognize(file: UploadFile = File(...)):
    if file.content_type not in ('image/png','image/jpeg','image/webp'):
        raise HTTPException(status_code=415, detail='Upload a PNG, JPEG, or WebP image')
    data = await file.read(8_000_001)
    if len(data) > 8_000_000:
        raise HTTPException(status_code=413, detail='Image larger than 8 MB')
    try:
        blocks = image_to_blocks(data)
        return {'result':identify(blocks),'ocr_blocks':blocks}
    except Exception as exc:
        # Do not echo internal paths or stack traces to clients.
        raise HTTPException(status_code=422, detail=f'Image processing failed: {type(exc).__name__}')

@app.post('/ai/recognize-from-text')
def recognize_text(req: OCRBlocksRequest):
    """Useful for testing logic without loading an OCR model."""
    return {'result':identify(req.blocks)}

@app.get('/ai/drugs/{drug_id}/side-effects')
def side_effects(drug_id: str, limit: int=20):
    if not 1 <= limit <= 100:
        raise HTTPException(status_code=422, detail='limit must be between 1 and 100')
    result = side_effect_lookup(drug_id,limit)
    if result is None: raise HTTPException(status_code=404,detail='Drug not found')
    return result

@app.post('/ai/check-interactions')
def check_interactions(req: InteractionRequest):
    return ddi_lookup(req.drug_ids)

class ExplanationRequest(BaseModel):
    drug_id: str
    other_drug_ids: list[str] = Field(default_factory=list, max_length=19)

@app.post('/ai/explain')
def explain(req: ExplanationRequest):
    """Safe Indonesian deterministic explanation; no LLM hallucination.
    The client must ask for confirmation of drug identity before calling.
    """
    info = side_effect_lookup(req.drug_id, limit=5)
    if info is None:
        raise HTTPException(status_code=404, detail='Drug not found')
    lines = [
        f"Informasi obat: {info['drug_name']}.",
        'Sistem menemukan istilah efek samping yang tercatat dalam sumber SIDER.',
        'Data ini tidak menjelaskan seberapa sering efek samping terjadi pada Anda.'
    ]
    if info['side_effects']:
        lines.append('Beberapa istilah dari sumber: ' + '; '.join(e['term'] for e in info['side_effects']) + '.')
        lines.append('Istilah medis tersebut belum diterjemahkan atau diperiksa dalam bahasa Indonesia.')
    interactions = None
    if req.other_drug_ids:
        interactions = ddi_lookup([req.drug_id] + req.other_drug_ids)
        if interactions.get('documented_interactions'):
            lines.append('Ada informasi interaksi yang perlu ditinjau oleh apoteker atau dokter. Periksa rincian sumber pada hasil pemeriksaan interaksi.')
        if interactions.get('unassessed_pairs'):
            lines.append('Sebagian kombinasi obat belum dapat dievaluasi dari referensi yang tersedia. Ini bukan berarti kombinasi tersebut aman.')
    lines.append('Jangan mengubah atau menghentikan obat tanpa berkonsultasi dengan tenaga kesehatan.')
    return {'status':'information_only', 'language':'id', 'text':' '.join(lines), 'drug_id':req.drug_id, 'source':info['source'], 'interactions':interactions,
            'disclaimer':'Informasi untuk demonstrasi, bukan nasihat klinis.'}
