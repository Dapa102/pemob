from app.models import Kategori


def test_tambah_tiga_jenis_dan_aturan_bisnis(client, auth, kategori_id):
    pengeluaran = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Makan siang",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 15000,
            "kategori_id": kategori_id,
        },
    )
    assert pengeluaran.status_code == 201, pengeluaran.text
    data = pengeluaran.json()
    assert data["kategori"] == "Makan"
    assert data["kategori_id"] == kategori_id
    assert data["bukti"] is None

    pemasukan = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Uang saku",
            "tanggal": "2026-10-05",
            "tipe": "pemasukan",
            "nominal": 50000,
            "kategori_id": kategori_id,
        },
    )
    assert pemasukan.status_code == 201
    # Kategori diabaikan untuk pemasukan.
    assert pemasukan.json()["kategori_id"] is None
    assert pemasukan.json()["kategori"] == "-"

    tanpa = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Belajar Flutter",
            "tanggal": "2026-10-05",
            "tipe": "tanpa",
            "nominal": 99999,
            "kategori_id": kategori_id,
        },
    )
    assert tanpa.status_code == 201
    assert tanpa.json()["nominal"] == 0
    assert tanpa.json()["kategori_id"] is None


def test_validasi_aturan_bisnis(client, auth, kategori_id):
    def kirim(**ubah):
        data = {
            "judul": "Uji",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 15000,
            "kategori_id": kategori_id,
        }
        data.update(ubah)
        return client.post("/kegiatan", headers=auth, json=data)

    assert kirim(nominal=0).status_code == 422
    assert kirim(kategori_id=None).status_code == 422
    assert kirim(kategori_id=999).status_code == 422
    assert kirim(judul="   ").status_code == 422
    assert kirim(nominal=-100).status_code == 422

    # Pemasukan tidak butuh kategori, tetapi tetap butuh nominal.
    assert (
        kirim(tipe="pemasukan", kategori_id=None, nominal=0).status_code
        == 422
    )
    assert (
        kirim(tipe="pemasukan", kategori_id=None, nominal=1000).status_code
        == 201
    )


def test_kategori_nonaktif_ditolak_kecuali_tetap_dipakai(
    client, auth, db_session, kegiatan_contoh
):
    kid = kegiatan_contoh["id"]
    kat_id = kegiatan_contoh["kategori_id"]

    with db_session() as db:
        kat = db.get(Kategori, kat_id)
        kat.aktif = False
        db.commit()

    # POST baru dengan kategori nonaktif ditolak.
    res = client.post(
        "/kegiatan",
        headers=auth,
        json={
            "judul": "Makan lagi",
            "tanggal": "2026-10-06",
            "tipe": "pengeluaran",
            "nominal": 10000,
            "kategori_id": kat_id,
        },
    )
    assert res.status_code == 422

    # Mengubah kegiatan lama yang tetap memakai kategori yang sama dibolehkan.
    put = client.put(
        f"/kegiatan/{kid}",
        headers=auth,
        json={
            "judul": "Makan siang (revisi)",
            "tanggal": "2026-10-05",
            "tipe": "pengeluaran",
            "nominal": 20000,
            "kategori_id": kat_id,
        },
    )
    assert put.status_code == 200, put.text
    assert put.json()["kategori_id"] == kat_id


def test_daftar_filter_urut_dan_paginasi(client, auth, kategori_id):
    lain = client.get("/kategori", headers=auth).json()[1]["id"]
    data = [
        ("Makan pagi", "2026-10-05", "pengeluaran", 15000, kategori_id, True),
        ("Angkot", "2026-10-05", "pengeluaran", 10000, lain, True),
        ("Freelance", "2026-10-06", "pemasukan", 50000, None, False),
        ("Belajar", "2026-10-07", "tanpa", 0, None, False),
    ]
    for judul, tanggal, tipe, nominal, kat, selesai in data:
        res = client.post(
            "/kegiatan",
            headers=auth,
            json={
                "judul": judul,
                "tanggal": tanggal,
                "tipe": tipe,
                "nominal": nominal,
                "kategori_id": kat,
                "selesai": selesai,
            },
        )
        assert res.status_code == 201, res.text

    semua = client.get("/kegiatan", headers=auth)
    assert semua.status_code == 200
    assert semua.headers["X-Total-Count"] == "4"
    assert len(semua.json()) == 4

    per_tanggal = client.get(
        "/kegiatan", headers=auth, params={"tanggal": "2026-10-05"}
    )
    assert per_tanggal.headers["X-Total-Count"] == "2"

    hanya_selesai = client.get(
        "/kegiatan", headers=auth, params={"selesai": "true"}
    )
    assert hanya_selesai.headers["X-Total-Count"] == "2"

    cari = client.get("/kegiatan", headers=auth, params={"q": "angkot"})
    hasil = cari.json()
    assert len(hasil) == 1
    assert hasil[0]["judul"] == "Angkot"

    per_kategori = client.get(
        "/kegiatan", headers=auth, params={"kategori_id": lain}
    )
    assert per_kategori.headers["X-Total-Count"] == "1"

    halaman = client.get(
        "/kegiatan", headers=auth, params={"limit": 2, "offset": 2}
    )
    assert len(halaman.json()) == 2
    assert halaman.headers["X-Total-Count"] == "4"

    terlama = client.get(
        "/kegiatan", headers=auth, params={"urut": "terlama"}
    ).json()
    assert [k["judul"] for k in terlama] == [
        "Makan pagi",
        "Angkot",
        "Freelance",
        "Belajar",
    ]


def test_isolasi_data_antar_pengguna(
    client, auth, auth_kedua, kegiatan_contoh
):
    kid = kegiatan_contoh["id"]

    daftar = client.get("/kegiatan", headers=auth_kedua)
    assert daftar.status_code == 200
    assert daftar.json() == []
    assert daftar.headers["X-Total-Count"] == "0"

    assert (
        client.get(f"/kegiatan/{kid}", headers=auth_kedua).status_code == 404
    )
    assert (
        client.put(
            f"/kegiatan/{kid}",
            headers=auth_kedua,
            json={
                "judul": "Diambil alih",
                "tanggal": "2026-10-05",
                "tipe": "tanpa",
            },
        ).status_code
        == 404
    )
    assert (
        client.patch(
            f"/kegiatan/{kid}",
            headers=auth_kedua,
            json={"selesai": True},
        ).status_code
        == 404
    )
    assert (
        client.delete(f"/kegiatan/{kid}", headers=auth_kedua).status_code
        == 404
    )

    # Data pemilik tetap utuh.
    assert client.get(f"/kegiatan/{kid}", headers=auth).status_code == 200


def test_patch_selesai_dan_validasi_gabungan(
    client, auth, kegiatan_contoh
):
    kid = kegiatan_contoh["id"]

    res = client.patch(
        f"/kegiatan/{kid}", headers=auth, json={"selesai": True}
    )
    assert res.status_code == 200, res.text
    assert res.json()["selesai"] is True

    # Nominal 0 pada pengeluaran tetap ditolak walau hanya PATCH nominal.
    invalid = client.patch(
        f"/kegiatan/{kid}", headers=auth, json={"nominal": 0}
    )
    assert invalid.status_code == 422

    # Ganti ke pemasukan: kategori otomatis dikosongkan.
    masuk = client.patch(
        f"/kegiatan/{kid}",
        headers=auth,
        json={"tipe": "pemasukan", "nominal": 25000},
    )
    assert masuk.status_code == 200, masuk.text
    assert masuk.json()["tipe"] == "pemasukan"
    assert masuk.json()["kategori_id"] is None

    # Ganti ke tanpa uang: nominal dan kategori ikut dikosongkan.
    tanpa = client.patch(
        f"/kegiatan/{kid}", headers=auth, json={"tipe": "tanpa"}
    )
    assert tanpa.status_code == 200, tanpa.text
    assert tanpa.json()["nominal"] == 0
    assert tanpa.json()["kategori_id"] is None


def test_put_dan_delete(client, auth, kegiatan_contoh):
    kid = kegiatan_contoh["id"]

    put = client.put(
        f"/kegiatan/{kid}",
        headers=auth,
        json={
            "judul": "Makan malam",
            "tanggal": "2026-10-06",
            "tipe": "pengeluaran",
            "nominal": 30000,
            "kategori_id": kegiatan_contoh["kategori_id"],
            "selesai": True,
        },
    )
    assert put.status_code == 200, put.text
    assert put.json()["judul"] == "Makan malam"
    assert put.json()["tanggal"] == "2026-10-06"

    hapus = client.delete(f"/kegiatan/{kid}", headers=auth)
    assert hapus.status_code == 204
    assert client.get(f"/kegiatan/{kid}", headers=auth).status_code == 404

    # Menghapus dua kali tetap 404, bukan galat server.
    assert client.delete(f"/kegiatan/{kid}", headers=auth).status_code == 404
