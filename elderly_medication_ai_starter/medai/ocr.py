from functools import lru_cache
from io import BytesIO
import numpy as np
from PIL import Image, ImageOps

@lru_cache(maxsize=1)
def reader():
    import easyocr  # optional dependency; lazy import
    import torch
    return easyocr.Reader(['en'], gpu=torch.cuda.is_available())


def image_to_blocks(data: bytes):
    with Image.open(BytesIO(data)) as source:
        img = ImageOps.exif_transpose(source).convert('RGB')
        if img.width * img.height > 20_000_000:
            raise ValueError('Image is too large')
        img.thumbnail((1800,1800))
        arr = np.asarray(img)
    raw = reader().readtext(arr, detail=1, paragraph=False)
    return [{'text':str(text),'confidence':round(float(score),4),'bbox':box} for box,text,score in raw]
