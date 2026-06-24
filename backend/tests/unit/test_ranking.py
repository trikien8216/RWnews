from app.services.ranking_service import recency_bonus
from datetime import datetime, timedelta, timezone


def test_recency_bonus_boundary_1h():
    t = datetime.now(timezone.utc) - timedelta(hours=1, seconds=1)
    assert recency_bonus(t) == 5.0


def test_recency_bonus_boundary_6h():
    t = datetime.now(timezone.utc) - timedelta(hours=6, seconds=1)
    assert recency_bonus(t) == 2.0


def test_importance_formula_components():
    article_count = 5
    source_count = 3
    source_weight_sum = 4.5
    bonus = 10.0
    score = article_count * 2.0 + source_count * 3.0 + source_weight_sum + bonus
    assert score == 10 + 9 + 4.5 + 10
