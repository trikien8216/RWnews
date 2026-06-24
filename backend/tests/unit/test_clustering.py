from app.clustering.keyword_extractor import extract_keywords
from app.clustering.similarity import compute_similarity, jaccard_similarity
from app.services.ranking_service import recency_bonus
from datetime import datetime, timedelta, timezone


def test_jaccard_identical():
    assert jaccard_similarity({"a", "b"}, {"a", "b"}) == 1.0


def test_jaccard_no_overlap():
    assert jaccard_similarity({"a"}, {"b"}) == 0.0


def test_jaccard_empty_sets():
    assert jaccard_similarity(set(), {"a"}) == 0.0
    assert jaccard_similarity(set(), set()) == 0.0


def test_jaccard_partial_overlap():
    assert jaccard_similarity({"a", "b", "c"}, {"b", "c", "d"}) == 0.5


def test_extract_keywords_filters_stopwords():
    keywords = extract_keywords("OpenAI là công ty công nghệ")
    assert "là" not in keywords
    assert "công" in keywords or "openai" in keywords


def test_recency_bonus_within_1h():
    now = datetime.now(timezone.utc)
    assert recency_bonus(now - timedelta(minutes=30)) == 10.0


def test_recency_bonus_within_6h():
    now = datetime.now(timezone.utc)
    assert recency_bonus(now - timedelta(hours=3)) == 5.0


def test_recency_bonus_within_24h():
    now = datetime.now(timezone.utc)
    assert recency_bonus(now - timedelta(hours=12)) == 2.0


def test_recency_bonus_old():
    now = datetime.now(timezone.utc)
    assert recency_bonus(now - timedelta(days=2)) == 0.0


def test_compute_similarity_high_match():
    a = extract_keywords("OpenAI releases GPT-6 model")
    b = extract_keywords("OpenAI releases GPT-6 officially")
    score = compute_similarity(a, b, b)
    assert score >= 0.35
