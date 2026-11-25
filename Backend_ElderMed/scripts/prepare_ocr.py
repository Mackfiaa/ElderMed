"""Provision the official English EasyOCR weights before starting the API."""

import easyocr

from app.config import Settings


def main() -> None:
    directory = Settings().ocr_model_dir.resolve()
    easyocr.Reader(
        ["en"],
        gpu=False,
        model_storage_directory=str(directory),
        user_network_directory=str(directory / "user_network"),
        download_enabled=True,
        verbose=False,
    )
    print(f"English EasyOCR detector and recognizer ready in {directory}")


if __name__ == "__main__":
    main()
