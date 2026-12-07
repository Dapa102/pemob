import os

from app.config import settings

JPG = b"\xff\xd8\xff\xe0" + b"0" * 100
PNG = b"\x89PNG\r\n\x1a\n" + b"0" * 100


def _unggah(
    client,
    auth,
    kid,
    isi: bytes = JPG,
    jenis: str = "image/jpeg",
    nama: str = "struk.jpg",
):
    return client.post(
        f"/kegiatan/{kid}/bukti",
        headers=auth,
        files={"berkas": (nama, isi, jenis)},
    )


def _path(relatif: str) -> str:
    return os.path.join(settings.upload_dir, os.path.basename(relatif))


def test_unggah_lalu_unduh_bukti(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]
    res = _unggah(client, auth, kid)
    assert res.status_code == 200, res.text
    data = res.json()
    assert data["bukti"].startswith("uploads/")
    assert data["bukti"].endswith(".jpg")
    assert os.path.exists(_path(data["bukti"]))

    unduh = client.get(f"/{data['bukti']}")
    assert unduh.status_code == 200
    assert unduh.content == JPG


def test_ganti_foto_menghapus_berkas_lama(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]
    pertama = _unggah(client, auth, kid).json()["bukti"]
    kedua = _unggah(
        client,
        auth,
        kid,
        isi=PNG,
        jenis="image/png",
        nama="struk.png",
    ).json()["bukti"]

    assert pertama != kedua
    assert kedua.endswith(".png")
    assert not os.path.exists(_path(pertama))
    assert os.path.exists(_path(kedua))


def test_format_dan_ukuran_bukti(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]

    salah_jenis = _unggah(
        client, auth, kid, isi=b"halo", jenis="text/plain", nama="a.txt"
    )
    assert salah_jenis.status_code == 415

    isi_palsu = _unggah(
        client, auth, kid, isi=b"bukan gambar", jenis="image/jpeg"
    )
    assert isi_palsu.status_code == 415

    terlalu_besar = _unggah(
        client,
        auth,
        kid,
        isi=b"\xff\xd8\xff\xe0" + b"0" * (settings.maks_ukuran_bukti + 1),
    )
    assert terlalu_besar.status_code == 413


def test_bukti_hanya_untuk_kegiatan_beruang(client, auth):
    res = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Belajar",
            "tanggal": "2026-10-05",
            "tipe": "tanpa",
        },
    )
    kid = res.json()["id"]
    unggah = _unggah(client, auth, kid)
    assert unggah.status_code == 400


def test_hapus_bukti_dan_hapus_kegiatan(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]
    bukti = _unggah(client, auth, kid).json()["bukti"]
    assert os.path.exists(_path(bukti))

    hapus = client.delete(f"/kegiatan/{kid}/bukti", headers=auth)
    assert hapus.status_code == 200, hapus.text
    assert hapus.json()["bukti"] is None
    assert not os.path.exists(_path(bukti))

    # Unggah lagi lalu hapus kegiatannya: berkas ikut terhapus.
    bukti2 = _unggah(client, auth, kid).json()["bukti"]
    assert os.path.exists(_path(bukti2))
    hapus_kegiatan = client.delete(f"/kegiatan/{kid}", headers=auth)
    assert hapus_kegiatan.status_code == 204
    assert not os.path.exists(_path(bukti2))


def test_bukti_terisolasi_antar_pengguna(
    client, auth_kedua, kegiatan_contoh
):
    kid = kegiatan_contoh["id"]
    assert _unggah(client, auth_kedua, kid).status_code == 404
    assert (
        client.delete(f"/kegiatan/{kid}/bukti", headers=auth_kedua).status_code
        == 404
    )
