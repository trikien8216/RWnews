from __future__ import annotations

import re
import unicodedata

STOPWORDS_VI = {
    "là", "và", "của", "có", "trong", "với", "cho", "các", "một", "được", "đã",
    "sẽ", "này", "đó", "như", "từ", "về", "khi", "để", "theo", "sau", "trên",
    "dưới", "còn", "cũng", "rất", "nhiều", "không", "hay", "hoặc", "nhưng",
    "vì", "nếu", "thì", "ra", "vào", "lên", "xuống", "tại", "bởi", "qua",
    "giữa", "trước", "sau", "đến", "cùng", "mới", "cũ", "nay", "hôm", "nay",
    "ngày", "năm", "tháng", "tuần", "giờ", "phút", "bài", "tin", "báo",
}


def normalize_text(text: str) -> str:
    text = text.lower().strip()
    text = unicodedata.normalize("NFD", text)
    text = "".join(c for c in text if unicodedata.category(c) != "Mn")
    return text


def extract_keywords(title: str) -> list[str]:
    title = normalize_text(title)
    tokens = re.findall(r"\w+", title)
    return [t for t in tokens if t not in STOPWORDS_VI and len(t) > 2]


def title_hash(title: str) -> str:
    import hashlib

    normalized = normalize_text(title)
    return hashlib.sha256(normalized.encode()).hexdigest()
