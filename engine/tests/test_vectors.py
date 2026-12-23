from tarot_ching.vectors import REPO_VECTORS, build


def test_committed_vectors_are_current():
    for name, text in build().items():
        path = REPO_VECTORS / name
        assert path.exists(), f"{path} is missing: run python -m tarot_ching.vectors"
        assert path.read_text(encoding="utf-8") == text, (
            f"{path} is out of date: run python -m tarot_ching.vectors and review the diff")
