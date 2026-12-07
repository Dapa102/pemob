from typing import Annotated

import jwt
from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm
from sqlalchemy import select

from ..config import settings
from ..deps import DbSession, UserAktif, get_current_user
from ..models import User
from ..schemas import (
    GantiPassword,
    RefreshInput,
    Token,
    UserCreate,
    UserOut,
    UserUpdate,
)
from ..security import (
    baca_token,
    buat_access_token,
    buat_refresh_token,
    cek_password,
    hash_password,
)

router = APIRouter(tags=["autentikasi"])


def _pasangan_token(user: User) -> Token:
    return Token(
        access_token=buat_access_token(user.id),
        refresh_token=buat_refresh_token(user.id),
        expires_in=settings.access_token_menit * 60,
    )


@router.post(
    "/auth/register",
    response_model=UserOut,
    status_code=status.HTTP_201_CREATED,
)
def register(data: UserCreate, db: DbSession):
    email = str(data.email).lower()
    if db.scalar(select(User).where(User.email == email)):
        raise HTTPException(status.HTTP_409_CONFLICT, "Email sudah terdaftar")
    user = User(
        nama=data.nama.strip(),
        email=email,
        password_hash=hash_password(data.password),
    )
    db.add(user)
    db.commit()
    db.refresh(user)
    return user


@router.post("/auth/login", response_model=Token)
def login(
    form: Annotated[OAuth2PasswordRequestForm, Depends()],
    db: DbSession,
):
    """Login memakai form `username` (berisi email) dan `password`."""
    user = db.scalar(select(User).where(User.email == form.username.lower()))
    # Pesan sengaja sama untuk email salah maupun password salah.
    if user is None or not cek_password(form.password, user.password_hash):
        raise HTTPException(
            status.HTTP_401_UNAUTHORIZED, "Email atau password salah"
        )
    if not user.aktif:
        raise HTTPException(
            status.HTTP_403_FORBIDDEN, "Akun dinonaktifkan oleh admin"
        )
    return _pasangan_token(user)


@router.post("/auth/refresh", response_model=Token)
def refresh(data: RefreshInput, db: DbSession):
    """Menukar refresh token dengan pasangan token baru.

    Access token ditolak agar token berumur pendek tidak dapat dipakai untuk
    memperpanjang dirinya sendiri.
    """
    gagal = HTTPException(
        status.HTTP_401_UNAUTHORIZED,
        "Refresh token tidak valid atau sudah kedaluwarsa",
    )
    try:
        payload = baca_token(data.refresh_token)
        if payload.get("jenis") != "refresh":
            raise jwt.InvalidTokenError("bukan refresh token")
        user_id = int(payload["sub"])
    except (jwt.InvalidTokenError, KeyError, ValueError):
        raise gagal from None

    user = db.get(User, user_id)
    if user is None:
        raise gagal
    if not user.aktif:
        raise HTTPException(
            status.HTTP_403_FORBIDDEN, "Akun dinonaktifkan oleh admin"
        )
    return _pasangan_token(user)


@router.get("/users/me", response_model=UserOut)
def profil_saya(user: UserAktif):
    return user


@router.patch("/users/me", response_model=UserOut)
def ubah_profil(data: UserUpdate, db: DbSession, user: UserAktif):
    """Tugas Pertemuan 11: target harian disimpan di akun server."""
    perubahan = data.model_dump(exclude_unset=True)
    if "nama" in perubahan and perubahan["nama"] is not None:
        user.nama = perubahan["nama"].strip()
    if (
        "target_harian" in perubahan
        and perubahan["target_harian"] is not None
    ):
        user.target_harian = perubahan["target_harian"]
    db.commit()
    db.refresh(user)
    return user


@router.post(
    "/auth/ganti-password",
    status_code=status.HTTP_204_NO_CONTENT,
)
def ganti_password(
    data: GantiPassword,
    db: DbSession,
    user: Annotated[User, Depends(get_current_user)],
):
    """Latihan Pertemuan 10: wajib login dan memverifikasi password lama."""
    if not cek_password(data.password_lama, user.password_hash):
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST, "Password lama salah"
        )
    user.password_hash = hash_password(data.password_baru)
    db.commit()
    return None
