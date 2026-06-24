from __future__ import annotations

def jaccard_similarity(set_a: set[str], set_b: set[str]) -> float:
    if not set_a or not set_b:
        return 0.0
    intersection = len(set_a & set_b)
    union = len(set_a | set_b)
    if union == 0:
        return 0.0
    return intersection / union


def compute_similarity(
    article_keywords: list[str],
    event_title_keywords: list[str],
    event_keywords: list[str] | None,
    threshold_title_weight: float = 0.6,
) -> float:
    article_set = set(article_keywords)
    event_title_set = set(event_title_keywords)
    event_kw_set = set(event_keywords or [])

    title_sim = jaccard_similarity(article_set, event_title_set)
    keyword_overlap = jaccard_similarity(article_set, event_kw_set | event_title_set)

    return threshold_title_weight * title_sim + (1 - threshold_title_weight) * keyword_overlap
