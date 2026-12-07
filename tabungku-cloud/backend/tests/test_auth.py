from sqlalchemy import select

from app.models import User


def test_register_berhasil_dan_email_dinormalkan(client):
    res = client.post(
        "/auth/register",
        json={
            "nama": "  Budi  ",
            "email": "Budi@Contoh.ID",
            "password": "rahasia123",
        },
    )
    assert res.status_code == 201, res.text
    data = res.json()
    assert data["email"] == "budi@contoh.id"
    assert data["nama"] == "Budi"
    assert data["target_harian"] == 20000
    assert "password" not in data
    assert "password_hash" not in data


def test_register_email_ganda_409(client, auth):
    res = client.post(
        "/auth/register",
        json={
            "nama": "Budi Lain",
            "email": "budi@contoh.id",
            "password": "rahasia123",
        },
    )
    assert res.status_code == 409


def test_password_tidak_memenuhi_aturan_422(client):
    kasus = [
        ("pendek1", "rahasia"),  # kurang dari 8 karakter
        ("tanpaangka", "rahasiasaja"),
        ("tanpahuruf", "12345678"),
    ]
    for nama, password in kasus:
        res = client.post(
            "/auth/register",
            json={
                "nama": nama,
                "email": f"{nama}@contoh.id",
                "password": password,
            },
        )
        assert res.status_code == 422, (password, res.text)


def test_login_salah_dan_tanpa_token(client, auth):
    salah = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "salah1234"},
    )
    assert salah.status_code == 401
    # Pesan tidak membocorkan apakah email atau password yang salah.
    assert "Email atau password salah" in salah.text

    tanpa = client.get("/users/me")
    assert tanpa.status_code == 401
    assert tanpa.headers["www-authenticate"] == "Bearer"


def test_profil_dan_ubah_target_harian(client, auth):
    awal = client.get("/users/me", headers=auth)
    assert awal.status_code == 200
    assert awal.json()["nama"] == "Budi"

    ubah = client.patch(
        "/users/me", headers=auth, json={"target_harian": 35000}
    )
    assert ubah.status_code == 200, ubah.text
    assert ubah.json()["target_harian"] == 35000

    lagi = client.get("/users/me", headers=auth)
    assert lagi.json()["target_harian"] == 35000

    negatif = client.patch(
        "/users/me", headers=auth, json={"target_harian": -1}
    )
    assert negatif.status_code == 422


def test_ubah_nama_dan_tolak_nama_kosong(client, auth):
    res = client.patch("/users/me", headers=auth, json={"nama": "Budi Baru"})
    assert res.status_code == 200
    assert res.json()["nama"] == "Budi Baru"

    kosong = client.patch("/users/me", headers=auth, json={"nama": "   "})
    assert kosong.status_code == 422


def test_refresh_token_menghasilkan_pasangan_baru(client):
    client.post(
        "/auth/register",
        json={
            "nama": "Budi",
            "email": "budi@contoh.id",
            "password": "rahasia123",
        },
    )
    login = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "rahasia123"},
    )
    token = login.json()

    res = client.post(
        "/auth/refresh", json={"refresh_token": token["refresh_token"]}
    )
    assert res.status_code == 200, res.text
    baru = res.json()
    assert baru["access_token"] != token["access_token"]
    assert baru["refresh_token"] != token["refresh_token"]

    # Access token tidak boleh dipakai sebagai refresh token.
    salah_jenis = client.post(
        "/auth/refresh", json={"refresh_token": token["access_token"]}
    )
    assert salah_jenis.status_code == 401

    rusak = client.post(
        "/auth/refresh", json={"refresh_token": "bukan.token.valid"}
    )
    assert rusak.status_code == 401


def test_akun_nonaktif_ditolak(client, db_session, auth):
    with db_session() as db:
        user = db.scalar(select(User).where(User.email == "budi@contoh.id"))
        assert user is not None
        user.aktif = False
        db.commit()

    assert client.get("/users/me", headers=auth).status_code == 403
    assert (
        client.post(
            "/auth/login",
            data={"username": "budi@contoh.id", "password": "rahasia123"},
        ).status_code
        == 403
    )


def test_ganti_password(client):
    client.post(
        "/auth/register",
        json={
            "nama": "Budi",
            "email": "budi@contoh.id",
            "password": "rahasia123",
        },
    )
    login = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "rahasia123"},
    )
    auth = {"Authorization": f"Bearer {login.json()['access_token']}"}

    salah = client.post(
        "/auth/ganti-password",
        headers=auth,
        json={"password_lama": "salah1234", "password_baru": "baru12345"},
    )
    assert salah.status_code == 400

    benar = client.post(
        "/auth/ganti-password",
        headers=auth,
        json={"password_lama": "rahasia123", "password_baru": "baru12345"},
    )
    assert benar.status_code == 204, benar.text

    lama = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "rahasia123"},
    )
    assert lama.status_code == 401

    baru = client.post(
        "/auth/login",
        data={"username": "budi@contoh.id", "password": "baru12345"},
    )
    assert baru.status_code == 200
