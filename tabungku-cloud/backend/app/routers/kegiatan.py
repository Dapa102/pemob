from datetime import date

from fastapi import (
    APIRouter,
    File,
    HTTPException,
    Query,
    Response,
    UploadFile,
    status,
)
from fastapi.exceptions import RequestValidationError
from pydantic import ValidationError
from sqlalchemy import func, select
from sqlalchemy.orm import Session, joinedload

from ..bukti import hapus_bukti, simpan_bukti
from ..deps import DbSession, UserAktif
from ..models import Kategori, Kegiatan, Tipe, User
from ..schemas import KegiatanInput, KegiatanOut, KegiatanPatch

router = APIRouter(prefix="/kegiatan", tags=["kegiatan"])


def _ambil_atau_404(db: Session, kegiatan_id: int, user: User) -> Kegiatan:
    """Kegiatan milik user lain dianggap tidak ada (404, bukan 403),
    agar orang lain tidak bisa menebak id mana yang ada."""
    k = db.get(Kegiatan, kegiatan_id)
    if k is None or k.user_id != user.id:
        raise HTTPException(
            status.HTTP_404_NOT_FOUND,
            "Kegiatan tidak ditemukan",
        )
    return k


def _cek_kategori(
    db: Session,
    data: KegiatanInput,
    lama: Kegiatan | None = None,
) -> None:
    if data.kategori_id is None:
        return
    kat = db.get(Kategori, data.kategori_id)
    tetap_sama = lama is not None and lama.kategori_id == data.kategori_id
    if kat is None or (not kat.aktif and not tetap_sama):
        raise RequestValidationError(
            [
                {
                    "type": "value_error",
                    "loc": ("body", "kategori_id"),
                    "msg": "kategori tidak ditemukan atau sudah nonaktif",
                    "input": data.kategori_id,
                }
            ]
        )


@router.get("", response_model=list[KegiatanOut])
def daftar_kegiatan(
    response: Response,
    db: DbSession,
    user: UserAktif,
    tanggal: date | None = None,
    tipe: Tipe | None = None,
    selesai: bool | None = None,
    q: str | None = Query(None, description="Cari di judul"),
    kategori_id: int | None = Query(None),
    urut: str = Query(
        "terbaru",
        pattern="^(terbaru|terlama)$",
        description="terbaru atau terlama",
    ),
    limit: int = Query(50, ge=1, le=200),
    offset: int = Query(0, ge=0),
):
    syarat = [Kegiatan.user_id == user.id]
    if tanggal:
        syarat.append(Kegiatan.tanggal == tanggal)
    if tipe:
        syarat.append(Kegiatan.tipe == tipe)
    if selesai is not None:
        syarat.append(Kegiatan.selesai == selesai)
    if q:
        syarat.append(Kegiatan.judul.contains(q))
    if kategori_id is not None:
        syarat.append(Kegiatan.kategori_id == kategori_id)

    total = db.scalar(
        select(func.count()).select_from(Kegiatan).where(*syarat)
    )
    response.headers["X-Total-Count"] = str(total)

    stmt = (
        select(Kegiatan)
        .options(joinedload(Kegiatan.kategori))
        .where(*syarat)
    )
    if urut == "terlama":
        stmt = stmt.order_by(Kegiatan.id.asc())
    else:
        stmt = stmt.order_by(Kegiatan.selesai, Kegiatan.id.desc())
    stmt = stmt.limit(limit).offset(offset)
    return db.scalars(stmt).unique().all()


@router.get("/{kegiatan_id}", response_model=KegiatanOut)
def detail_kegiatan(kegiatan_id: int, db: DbSession, user: UserAktif):
    return _ambil_atau_404(db, kegiatan_id, user)


@router.post(
    "",
    response_model=KegiatanOut,
    status_code=status.HTTP_201_CREATED,
)
def tambah_kegiatan(data: KegiatanInput, db: DbSession, user: UserAktif):
    _cek_kategori(db, data)
    k = Kegiatan(**data.model_dump(), user_id=user.id)
    db.add(k)
    db.commit()
    db.refresh(k)
    return k


@router.put("/{kegiatan_id}", response_model=KegiatanOut)
def ganti_kegiatan(
    kegiatan_id: int,
    data: KegiatanInput,
    db: DbSession,
    user: UserAktif,
):
    k = _ambil_atau_404(db, kegiatan_id, user)
    _cek_kategori(db, data, lama=k)
    for kolom, nilai in data.model_dump().items():
        setattr(k, kolom, nilai)
    db.commit()
    db.refresh(k)
    return k


@router.patch("/{kegiatan_id}", response_model=KegiatanOut)
def ubah_sebagian(
    kegiatan_id: int,
    data: KegiatanPatch,
    db: DbSession,
    user: UserAktif,
):
    """Contoh: {"selesai": true} untuk mencentang kegiatan."""
    k = _ambil_atau_404(db, kegiatan_id, user)
    gabungan = KegiatanOut.model_validate(k).model_dump()
    gabungan.update(data.model_dump(exclude_unset=True))
    try:
        # Validasi ulang agar aturan bisnis tetap berlaku setelah digabung.
        valid = KegiatanInput.model_validate(gabungan)
    except ValidationError as e:
        raise RequestValidationError(
            e.errors(include_url=False, include_context=False)
        ) from e
    _cek_kategori(db, valid, lama=k)
    for kolom, nilai in valid.model_dump().items():
        setattr(k, kolom, nilai)
    db.commit()
    db.refresh(k)
    return k


@router.delete(
    "/{kegiatan_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
def hapus_kegiatan(kegiatan_id: int, db: DbSession, user: UserAktif):
    k = _ambil_atau_404(db, kegiatan_id, user)
    path = k.bukti
    db.delete(k)
    db.commit()
    # Berkas dihapus setelah commit berhasil.
    hapus_bukti(path)
    return None


@router.post("/{kegiatan_id}/bukti", response_model=KegiatanOut)
async def unggah_bukti(
    kegiatan_id: int,
    berkas: UploadFile = File(...),
    *,
    db: DbSession,
    user: UserAktif,
):
    """Unggah foto struk (multipart/form-data, field `berkas`). Foto lama diganti."""
    k = _ambil_atau_404(db, kegiatan_id, user)
    if k.tipe == Tipe.tanpa:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "Bukti hanya untuk pemasukan/pengeluaran",
        )
    lama = k.bukti
    k.bukti = await simpan_bukti(berkas)
    db.commit()
    db.refresh(k)
    hapus_bukti(lama)
    return k


@router.delete("/{kegiatan_id}/bukti", response_model=KegiatanOut)
def hapus_bukti_kegiatan(
    kegiatan_id: int,
    db: DbSession,
    user: UserAktif,
):
    k = _ambil_atau_404(db, kegiatan_id, user)
    lama = k.bukti
    k.bukti = None
    db.commit()
    db.refresh(k)
    hapus_bukti(lama)
    return k
