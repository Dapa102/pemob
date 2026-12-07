from datetime import date, timedelta

from app.models import Pengumuman


def test_pengumuman_hanya_yang_sedang_tayang(client, auth, db_session):
    hari_ini = date.today()
    with db_session() as db:
        db.add_all(
            [
                Pengumuman(
                    judul="Sedang tayang",
                    isi="Isi pengumuman aktif",
                    mulai=hari_ini - timedelta(days=1),
                    selesai=hari_ini + timedelta(days=1),
                ),
                Pengumuman(
                    judul="Akan datang",
                    isi="Belum tayang",
                    mulai=hari_ini + timedelta(days=1),
                    selesai=hari_ini + timedelta(days=3),
                ),
                Pengumuman(
                    judul="Sudah berakhir",
                    isi="Sudah lewat",
                    mulai=hari_ini - timedelta(days=5),
                    selesai=hari_ini - timedelta(days=1),
                ),
            ]
        )
        db.commit()

    res = client.get("/pengumuman", headers=auth)
    assert res.status_code == 200, res.text
    data = res.json()
    assert [p["judul"] for p in data] == ["Sedang tayang"]
    assert data[0]["isi"] == "Isi pengumuman aktif"

    tanpa_token = client.get("/pengumuman")
    assert tanpa_token.status_code == 401
