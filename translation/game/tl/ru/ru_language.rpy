# Register ru after the shipped language list and before screens are opened.
image vnr_ru_language_flag = Composite(
    (640, 360),
    (0, 0), Solid("#ffffff", xysize=(640, 120)),
    (0, 120), Solid("#0039a6", xysize=(640, 120)),
    (0, 240), Solid("#d52b1e", xysize=(640, 120)),
)

init 1 python:
    if not any(language["value"] == "ru" for language in languages):
        languages.append({
            "image": "vnr_ru_language_flag",
            "name": "Русский",
            "value": "ru",
        })
        maxRows = ceil(len(languages) / 4)
        maxItems = len(languages) if len(languages) <= 4 else 4 * maxRows
