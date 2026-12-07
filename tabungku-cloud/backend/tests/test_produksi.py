import pytest
from pydantic import ValidationError

from app.config import JWT_SECRET_BAWAAN, Settings


def test_produksi_menolak_rahasia_bawaan():
    with pytest.raises(ValidationError):
        Settings(app_env="production", jwt_secret=JWT_SECRET_BAWAAN)


def test_produksi_menolak_rahasia_pendek():
    with pytest.raises(ValidationError):
        Settings(app_env="production", jwt_secret="pendek")


def test_produksi_menerima_rahasia_panjang():
    s = Settings(app_env="production", jwt_secret="x" * 40)
    assert s.produksi is True
    assert len(s.jwt_secret) == 40


def test_pengembangan_menerima_rahasia_bawaan():
    s = Settings(app_env="development", jwt_secret=JWT_SECRET_BAWAAN)
    assert s.produksi is False


def test_health_dan_info(client):
    health = client.get("/health")
    assert health.status_code == 200
    assert health.json()["database"] == "ok"

    info = client.get("/info")
    assert info.status_code == 200
    assert {"nama_aplikasi", "versi", "zona_waktu"} <= info.json().keys()

    root = client.get("/")
    assert root.status_code == 200
    assert "TabungKu" in root.json()["pesan"]
