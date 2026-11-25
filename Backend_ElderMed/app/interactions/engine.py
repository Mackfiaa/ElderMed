from datetime import UTC, datetime

from .models import CheckInput, CheckResult, Rule


def evaluate(request: CheckInput, rules: list[Rule]) -> CheckResult:
    """Rules come from a single snapshot of reviewed, active product pairs."""
    count = len(request.medicine_ids)
    pairs = count * (count - 1) // 2
    assessed = sum(rule.severity != "UNKNOWN" for rule in rules)
    severities = {rule.severity for rule in rules}
    if "DANGEROUS" in severities:
        status = "DANGEROUS"
        message = "Ada pasangan dengan interaksi serius menurut aturan yang ditinjau."
    elif "CAUTION" in severities:
        status = "CAUTION"
        message = "Ada pasangan dengan potensi interaksi yang memerlukan perhatian."
    elif severities == {"SAFE"} and assessed == pairs:
        status = "SAFE"
        message = (
            "Aturan yang ditinjau tidak mencatat interaksi "
            "untuk seluruh pasangan yang diperiksa."
        )
    else:
        status = "UNKNOWN"
        message = "Bukti yang tersedia belum cukup untuk menilai kombinasi ini."
    if not pairs:
        message += " Pemeriksaan memerlukan dua obat berbeda."
    elif pairs > assessed:
        message += (
            f" {pairs - assessed} dari {pairs} pasangan belum memiliki kesimpulan."
        )
    return CheckResult(
        **request.model_dump(),
        status=status,
        summary_message=message,
        rules=rules,
        references=list(dict.fromkeys(r.source for r in rules)),
        checked_at=datetime.now(UTC),
    )
