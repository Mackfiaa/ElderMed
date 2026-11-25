import re

from .models import Candidate, Outcome
from .ocr import TextBlock

# Keep decimal doses and concentrations together so 0.5 mg cannot match 5 mg.
AMOUNT = r"\d+(?:[.,]\d+)?\s*(?:mcg|mg|ml|g|iu|%)"
STRENGTH = re.compile(
    rf"(?<![\w.,]){AMOUNT}(?:\s*/\s*(?:\d+(?:[.,]\d+)?\s*)?(?:ml|g))?(?!\w)",
    re.IGNORECASE,
)


def compact_strength(text: str) -> str:
    return "".join(text.casefold().replace(",", ".").split())


def words(text: str) -> str:
    return " ".join(re.findall(r"\w+(?:[.,]\d+)?|/", text.casefold().replace(",", ".")))


def recognize_blocks(blocks: list[TextBlock], products: list[dict]) -> Outcome:
    text = "\n".join(block.text for block in blocks if block.text)
    lines = [
        (words(b.text), b.confidence) for b in blocks if b.text and b.confidence >= 0.5
    ]
    if not lines:
        return Outcome(
            status="RETAKE_REQUIRED",
            ocr_text=text,
            image_quality_ok=False,
            quality_message="Teks belum terbaca. Foto ulang satu kemasan dengan jelas.",
        )
    brands = set()
    matches = []
    for product in products:
        brand = words(product["brand"])
        generic = words(product["generic_name"])
        strength = words(product["strength"])
        brand_scores = [
            score for line, score in lines if brand and f" {brand} " in f" {line} "
        ]
        if brand_scores:
            brands.add(brand)
        generic_scores = [
            score for line, score in lines if line in {generic, f"{generic} {strength}"}
        ]
        if brand_scores or generic_scores:
            matches.append(
                (
                    bool(brand_scores),
                    Candidate(
                        **product, confidence=max(brand_scores or generic_scores)
                    ),
                )
            )
    if len(brands) > 1:
        return Outcome(
            status="RETAKE_REQUIRED",
            ocr_text=text,
            package_count_detected=len(brands),
            quality_message="Terdeteksi beberapa merek. Foto ulang satu kemasan.",
        )
    candidates = [candidate for branded, candidate in matches if branded or not brands]
    strengths = {
        compact_strength(match.group())
        for block in blocks
        if block.confidence >= 0.5
        for match in STRENGTH.finditer(block.text)
    }
    if strengths:
        candidates = [
            c for c in candidates if compact_strength(c.strength) in strengths
        ]
    variants = [
        c
        for c in candidates
        if c.variant
        and words(c.variant)
        and any(f" {words(c.variant)} " in f" {line} " for line, _ in lines)
    ]
    if variants:
        candidates = variants
    if not candidates:
        return Outcome(
            status="FALLBACK_CATALOG",
            ocr_text=text,
            quality_message="Obat belum cocok. Pilih dari katalog.",
        )
    candidates.sort(key=lambda c: (-c.confidence, c.brand, c.strength, str(c.drug_id)))
    return Outcome(
        status="PENDING_CONFIRMATION",
        ocr_text=text,
        candidate_drugs=candidates,
        confidence=candidates[0].confidence,
        package_count_detected=1,
        quality_message="Cocokkan nama, varian dan kekuatan dengan label kemasan.",
    )
