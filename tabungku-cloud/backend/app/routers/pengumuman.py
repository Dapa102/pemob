from datetime import date

from fastapi import APIRouter
from sqlalchemy import select

from ..deps import DbSession, UserAktif
from ..models import Pengumuman
from ..schemas import PengumumanOut

router = APIRouter(prefix="/pengumuman", tags=["pengumuman"])


@router.get("", response_model=list[PengumumanOut])
def daftar_pengumuman(db: DbSession, _: UserAktif):
    """Pengumuman yang sedang tayang (proyek akhir Pertemuan 14)."""
    hari_ini = date.today()
    stmt = (
        select(Pengumuman)
        .where(Pengumuman.mulai <= hari_ini, Pengumuman.selesai >= hari_ini)
        .order_by(Pengumuman.mulai.desc(), Pengumuman.id.desc())
    )
    return db.scalars(stmt).all()
