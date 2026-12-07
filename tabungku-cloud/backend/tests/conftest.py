"""Konfigurasi pytest untuk backend TabungKu.

DATABASE_URL dan UPLOAD_DIR di-set sebelum `app` diimpor karena
app.database dan app.config membaca environment saat modul dimuat.
Pengujian memakai SQLite di memori, bukan MySQL, agar cepat dan tidak
menyentuh data pengembangan.
"""
import os
import tempfile

os.environ.setdefault("APP_ENV", "testing")
os.environ.setdefault("DATABASE_URL", "sqlite://")
os.environ.setdefault("JWT_SECRET", "kunci-uji-tabungku-minimal-32-karakter")
os.environ.setdefault("UPLOAD_DIR", tempfile.mkdtemp(prefix="tabungku-uji-"))

import pytest  # noqa: E402
from fastapi.testclient import TestClient  # noqa: E402
from sqlalchemy import create_engine, event  # noqa: E402
from sqlalchemy.orm import sessionmaker  # noqa: E402
from sqlalchemy.pool import StaticPool  # noqa: E402

from app.database import Base, get_db  # noqa: E402
from app.main import app  # noqa: E402
from app.models import Kategori  # noqa: E402

KATEGORI = ["Makan", "Transport", "Belajar", "Hiburan", "Lainnya"]


@pytest.fixture
def db_session():
    """Factory session pada satu database SQLite di memori."""
    # StaticPool: semua koneksi memakai database memori yang sama.
    engine = create_engine(
        "sqlite://",
        connect_args={"check_same_thread": False},
        poolclass=StaticPool,
    )

    # SQLite mematikan foreign key secara bawaan; aktifkan agar perilaku
    # mendekati MySQL (misalnya ON DELETE CASCADE).
    @event.listens_for(engine, "connect")
    def _aktifkan_fk(dbapi_connection, _record):
        cursor = dbapi_connection.cursor()
        cursor.execute("PRAGMA foreign_keys=ON")
        cursor.close()

    Base.metadata.create_all(engine)
    Sesi = sessionmaker(
        bind=engine, autoflush=False, expire_on_commit=False
    )
    with Sesi() as db:
        db.add_all(
            Kategori(nama=nama, urutan=i)
            for i, nama in enumerate(KATEGORI, 1)
        )
        db.commit()
    yield Sesi
    engine.dispose()


@pytest.fixture
def client(db_session):
    def get_db_uji():
        db = db_session()
        try:
            yield db
        finally:
            db.close()

    # Ganti dependency get_db dengan database uji.
    app.dependency_overrides[get_db] = get_db_uji
    with TestClient(app) as c:
        yield c
    app.dependency_overrides.clear()


def daftar_dan_login(
    client: TestClient,
    email: str = "budi@contoh.id",
    password: str = "rahasia123",
    nama: str = "Budi",
) -> dict:
    """Mendaftarkan akun lalu mengembalikan header Authorization."""
    client.post(
        "/auth/register",
        json={"nama": nama, "email": email, "password": password},
    )
    res = client.post(
        "/auth/login",
        data={"username": email, "password": password},
    )
    assert res.status_code == 200, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


def login(client: TestClient, email: str, password: str = "rahasia123") -> dict:
    res = client.post(
        "/auth/login",
        data={"username": email, "password": password},
    )
    assert res.status_code == 200, res.text
    return {"Authorization": f"Bearer {res.json()['access_token']}"}


@pytest.fixture
def auth(client) -> dict:
    return daftar_dan_login(client)


@pytest.fixture
def auth_kedua(client) -> dict:
    return daftar_dan_login(
        client, email="siti@contoh.id", nama="Siti"
    )


@pytest.fixture
def kategori_id(client, auth) -> int:
    res = client.get("/kategori", headers=auth)
    assert res.status_code == 200, res.text
    return res.json()[0]["id"]


def buat_kegiatan(
    client: TestClient,
    auth: dict,
    *,
    judul: str = "Makan siang",
    tanggal: str = "2026-10-05",
    tipe: str = "pengeluaran",
    nominal: int = 15000,
    kategori_id: int | None = 1,
    selesai: bool = False,
) -> dict:
    res = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": judul,
            "tanggal": tanggal,
            "tipe": tipe,
            "nominal": nominal,
            "kategori_id": kategori_id,
            "selesai": selesai,
        },
    )
    assert res.status_code == 201, res.text
    return res.json()


@pytest.fixture
def kegiatan_contoh(client, auth, kategori_id) -> dict:
    """Satu pengeluaran siap pakai untuk test bukti dan laporan."""
    return buat_kegiatan(
        client,
        auth,
        judul="Makan siang",
        kategori_id=kategori_id,
    )
