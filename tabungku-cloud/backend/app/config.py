# Konfigurasi backend TabungKu.
# Nilai dibaca dari environment variable; docker-compose mengisi DATABASE_URL.
from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

JWT_SECRET_BAWAAN = "kunci-pengembangan-jangan-dipakai-di-produksi"


class Settings(BaseSettings):
    """Konfigurasi aplikasi dari environment variable."""

    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    database_url: str = (
        "mysql+pymysql://tabungku:rahasia_tabungku@localhost:3307/tabungku"
    )
    nama_aplikasi: str = "TabungKu API"
    versi: str = "1.0.0"
    zona_waktu: str = "Asia/Jakarta"

    # "development" atau "production" (Pertemuan 14).
    app_env: str = "development"

    # JWT: kunci rahasia WAJIB diganti lewat .env (JWT_SECRET).
    jwt_secret: str = JWT_SECRET_BAWAAN
    jwt_algoritma: str = "HS256"
    access_token_menit: int = 60
    refresh_token_menit: int = 7 * 24 * 60

    # Foto bukti struk (di docker-compose dipasang sebagai volume).
    upload_dir: str = "/data/uploads"
    maks_ukuran_bukti: int = 2 * 1024 * 1024  # 2 MB

    # Asal yang boleh memanggil API dari browser, dipisah koma.
    cors_origins: str = ""

    @property
    def produksi(self) -> bool:
        return self.app_env == "production"

    @model_validator(mode="after")
    def cek_produksi(self):
        if self.produksi and (
            self.jwt_secret == JWT_SECRET_BAWAAN or len(self.jwt_secret) < 32
        ):
            raise ValueError(
                "JWT_SECRET wajib diganti (minimal 32 karakter) di produksi"
            )
        return self


settings = Settings()
