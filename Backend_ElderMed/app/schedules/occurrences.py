from app.schedules.models import Dose

DOSES = """select o.*,
           coalesce(o.drug_id::text,'manual-'||o.schedule_id::text) as product_id
           from public.dose_occurrences o"""


def dose(row: dict) -> Dose:
    return Dose.model_validate(row | {"drug_id": row["product_id"]})
