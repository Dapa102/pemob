import random
from datetime import date, timedelta

from sqlalchemy import select

from app.database import SessionLocal
from app.models import Kategori, Kegiatan, Pengguna, Tipe
from app.security import hash_password

# Tiga akun contoh, semuanya memakai password yang sama agar mudah diuji.
AKUN = [
    ("Budi", "budi@contoh.id", 20000),
    ("Siti", "siti@contoh.id", 25000),
    ("Rina", "rina@contoh.id", 15000),
]
PASSWORD = "rahasia123"

KATEGORI_CADANGAN = ["Makan", "Transport", "Belajar", "Hiburan", "Lainnya"]

CATATAN = [
    ("Sarapan dan makan siang", "pengeluaran", 15000),
    ("Naik angkot ke kampus", "pengeluaran", 8000),
    ("Uang saku harian", "pemasukan", 50000),
    ("Belajar Flutter di perpustakaan", "tanpa", 0),
    ("Freelance desain poster", "pemasukan", 150000),
    ("Nonton film akhir pekan", "pengeluaran", 35000),
    ("Fotokopi materi kuliah", "pengeluaran", 6000),
]


def pastikan_kategori(db) -> list[Kategori]:
    for i, nama in enumerate(KATEGORI_CADANGAN, 1):
        if db.scalar(select(Kategori).where(Kategori.nama == nama)) is None:
            db.add(Kategori(nama=nama, urutan=i))
    db.commit()
    return list(db.scalars(select(Kategori).order_by(Kategori.urutan)))


def pastikan_pengguna(db) -> list[Pengguna]:
    hasil = []
    for nama, email, target in AKUN:
        pengguna = db.scalar(select(Pengguna).where(Pengguna.email == email))
        if pengguna is None:
            pengguna = Pengguna(
                nama=nama,
                email=email,
                password_hash=hash_password(PASSWORD),
                target_harian=target,
            )
            db.add(pengguna)
        hasil.append(pengguna)
    db.commit()
    for pengguna in hasil:
        db.refresh(pengguna)
    return hasil


def seed() -> None:
    random.seed(42)
    with SessionLocal() as db:
        kategori = pastikan_kategori(db)
        pengguna = pastikan_pengguna(db)

        pengeluaran = [k for k in kategori if k.nama != "Lainnya"]
        ditambah = 0
        for orang in pengguna:
            # Jangan menggandakan data bila skrip dijalankan ulang.
            if db.scalar(
                select(Kegiatan.id).where(Kegiatan.user_id == orang.id).limit(1)
            ):
                continue

            hari_ini = date.today()
            for mundur in range(30, -1, -1):
                tanggal = hari_ini - timedelta(days=mundur)
                for _ in range(random.randint(1, 3)):
                    judul, tipe, nominal = random.choice(CATATAN)
                    if tipe == "pengeluaran":
                        nominal += random.randrange(0, 5000, 1000)
                    kegiatan = Kegiatan(
                        user_id=orang.id,
                        judul=judul,
                        tanggal=tanggal,
                        tipe=Tipe(tipe),
                        nominal=nominal,
                        selesai=random.random() < 0.6,
                        kategori_id=(
                            random.choice(pengeluaran).id
                            if tipe == "pengeluaran"
                            else None
                        ),
                    )
                    db.add(kegiatan)
                    ditambah += 1
            db.commit()

        print(
            f"Selesai: {len(pengguna)} akun, {len(kategori)} kategori, "
            f"{ditambah} kegiatan baru. Password demo: {PASSWORD}"
        )


if __name__ == "__main__":
    seed()
