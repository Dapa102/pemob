from tests.conftest import buat_kegiatan


def test_skenario_satu_hari_modul_7(client, auth, kategori_id):
    data = [
        ("Kuliah pagi dan makan siang", "pengeluaran", 15000, kategori_id, True),
        ("Pulang naik angkot", "pengeluaran", 10000, None, True),
        ("Kerja freelance desain poster", "pemasukan", 50000, None, False),
        ("Belajar Flutter di perpustakaan", "tanpa", 0, None, False),
    ]

    # Kategori transport adalah kategori kedua dari data awal.
    transport = client.get("/kategori", headers=auth).json()[1]["id"]
    for judul, tipe, nominal, kat, selesai in data:
        if judul == "Pulang naik angkot":
            kat = transport
        buat_kegiatan(
            client,
            auth,
            judul=judul,
            tipe=tipe,
            nominal=nominal,
            kategori_id=kat,
            selesai=selesai,
        )

    lap = client.get(
        "/laporan/harian",
        headers=auth,
        params={"tanggal": "2026-10-05"},
    )
    assert lap.status_code == 200, lap.text
    hasil = lap.json()
    assert hasil["jumlah_kegiatan"] == 4
    assert hasil["selesai"] == 2
    assert hasil["pemasukan"] == 50000
    assert hasil["pengeluaran"] == 25000
    assert hasil["tabungan"] == 25000
    assert hasil["per_kategori"] == [
        {"kategori": "Makan", "total": 15000},
        {"kategori": "Transport", "total": 10000},
    ]


def test_rentang_tujuh_hari_dan_hari_kosong(client, auth, kategori_id):
    buat_kegiatan(
        client,
        auth,
        judul="Hari pertama",
        tanggal="2026-10-04",
        nominal=10000,
        kategori_id=kategori_id,
    )
    buat_kegiatan(
        client,
        auth,
        judul="Hari ketiga",
        tanggal="2026-10-06",
        tipe="pemasukan",
        nominal=30000,
        kategori_id=None,
    )

    res = client.get(
        "/laporan/rentang",
        headers=auth,
        params={"mulai": "2026-10-04", "sampai": "2026-10-10"},
    )
    assert res.status_code == 200, res.text
    data = res.json()
    assert data["jumlah_hari"] == 7
    assert len(data["hari"]) == 7
    assert data["hari"][0]["tanggal"] == "2026-10-04"
    assert data["hari"][0]["pengeluaran"] == 10000
    assert data["hari"][1]["jumlah_kegiatan"] == 0
    assert data["hari"][2]["pemasukan"] == 30000
    assert data["hari"][-1]["tanggal"] == "2026-10-10"


def test_rentang_tidak_valid(client, auth):
    terbalik = client.get(
        "/laporan/rentang",
        headers=auth,
        params={"mulai": "2026-10-10", "sampai": "2026-10-01"},
    )
    assert terbalik.status_code == 400

    terlalu_panjang = client.get(
        "/laporan/rentang",
        headers=auth,
        params={"mulai": "2026-10-01", "sampai": "2026-11-05"},
    )
    assert terlalu_panjang.status_code == 400


def test_laporan_bulanan(client, auth, kategori_id):
    buat_kegiatan(
        client,
        auth,
        judul="Makan",
        tanggal="2026-10-05",
        nominal=15000,
        kategori_id=kategori_id,
        selesai=True,
    )
    buat_kegiatan(
        client,
        auth,
        judul="Gaji freelance",
        tanggal="2026-10-05",
        tipe="pemasukan",
        nominal=50000,
        kategori_id=None,
        selesai=True,
    )
    buat_kegiatan(
        client,
        auth,
        judul="Uang saku",
        tanggal="2026-10-06",
        tipe="pemasukan",
        nominal=10000,
        kategori_id=None,
    )

    res = client.get(
        "/laporan/bulanan",
        headers=auth,
        params={"tahun": 2026, "bulan": 10},
    )
    assert res.status_code == 200, res.text
    data = res.json()
    assert data["tahun"] == 2026
    assert data["bulan"] == 10
    assert data["jumlah_kegiatan"] == 3
    assert data["selesai"] == 2
    assert data["pemasukan"] == 60000
    assert data["pengeluaran"] == 15000
    assert data["tabungan"] == 45000
    assert data["per_kategori"] == [{"kategori": "Makan", "total": 15000}]
    assert data["jumlah_hari"] == 31
    # 5 Okt: 35.000 >= 20.000 (tercapai); 6 Okt: 10.000 (belum).
    assert data["hari_target_tercapai"] == 1

    salah = client.get(
        "/laporan/bulanan",
        headers=auth,
        params={"tahun": 2026, "bulan": 13},
    )
    assert salah.status_code == 422


def test_hari_target_mengikuti_target_pengguna(client, auth, kategori_id):
    client.patch("/users/me", headers=auth, json={"target_harian": 40000})
    buat_kegiatan(
        client,
        auth,
        judul="Pemasukan",
        tanggal="2026-10-05",
        tipe="pemasukan",
        nominal=50000,
        kategori_id=None,
    )
    data = client.get(
        "/laporan/bulanan",
        headers=auth,
        params={"tahun": 2026, "bulan": 10},
    ).json()
    assert data["hari_target_tercapai"] == 1

    client.patch("/users/me", headers=auth, json={"target_harian": 60000})
    data = client.get(
        "/laporan/bulanan",
        headers=auth,
        params={"tahun": 2026, "bulan": 10},
    ).json()
    assert data["hari_target_tercapai"] == 0


def test_ekspor_csv(client, auth, kategori_id):
    buat_kegiatan(
        client,
        auth,
        judul="Makan, minum",
        tanggal="2026-10-05",
        nominal=15000,
        kategori_id=kategori_id,
        selesai=True,
    )
    buat_kegiatan(
        client,
        auth,
        judul="Uang saku",
        tanggal="2026-10-06",
        tipe="pemasukan",
        nominal=50000,
        kategori_id=None,
    )

    res = client.get(
        "/laporan/ekspor.csv",
        headers=auth,
        params={"mulai": "2026-10-01", "sampai": "2026-10-31"},
    )
    assert res.status_code == 200, res.text
    assert res.headers["content-type"].startswith("text/csv")
    assert "attachment" in res.headers["content-disposition"]
    assert (
        'filename="kegiatan-2026-10-01-2026-10-31.csv"'
        in res.headers["content-disposition"]
    )
    baris = res.text.strip().splitlines()
    assert baris[0] == "tanggal,judul,tipe,kategori,nominal,selesai"
    assert len(baris) == 3
    assert "2026-10-05" in baris[1]
    assert '"Makan, minum"' in baris[1]
    assert "ya" in baris[1]
    assert "tidak" in baris[2]

    terbalik = client.get(
        "/laporan/ekspor.csv",
        headers=auth,
        params={"mulai": "2026-10-31", "sampai": "2026-10-01"},
    )
    assert terbalik.status_code == 400

    terlalu_panjang = client.get(
        "/laporan/ekspor.csv",
        headers=auth,
        params={"mulai": "2026-01-01", "sampai": "2027-01-02"},
    )
    assert terlalu_panjang.status_code == 400


def test_laporan_terisolasi_antar_pengguna(
    client, auth_kedua, kategori_id, auth
):
    buat_kegiatan(
        client,
        auth,
        judul="Milik Budi",
        tanggal="2026-10-05",
        nominal=15000,
        kategori_id=kategori_id,
    )

    harian = client.get(
        "/laporan/harian",
        headers=auth_kedua,
        params={"tanggal": "2026-10-05"},
    ).json()
    assert harian["jumlah_kegiatan"] == 0
    assert harian["tabungan"] == 0
    assert harian["per_kategori"] == []

    bulanan = client.get(
        "/laporan/bulanan",
        headers=auth_kedua,
        params={"tahun": 2026, "bulan": 10},
    ).json()
    assert bulanan["jumlah_kegiatan"] == 0

    csv = client.get(
        "/laporan/ekspor.csv",
        headers=auth_kedua,
        params={"mulai": "2026-10-01", "sampai": "2026-10-31"},
    ).text.strip().splitlines()
    assert len(csv) == 1
