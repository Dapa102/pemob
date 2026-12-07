import calendar
import csv
import io
from datetime import date, timedelta

from fastapi import APIRouter, Depends, HTTPException, Query, Response, status
from sqlalchemy import text
from sqlalchemy.orm import Session

from ..database import get_db
from ..deps import UserAktif

router = APIRouter(prefix="/laporan", tags=["laporan"])

# Query agregasi satu hari. CASE WHEN memilah pemasukan/pengeluaran,
# COALESCE mengganti NULL (saat tidak ada baris) dengan 0.
_QUERY_HARIAN = text(
    """
    SELECT COUNT(*) AS jumlah,
           COALESCE(SUM(selesai), 0) AS selesai,
           COALESCE(SUM(CASE WHEN tipe = 'pemasukan' THEN nominal END), 0)
               AS pemasukan,
           COALESCE(SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal END), 0)
               AS pengeluaran
    FROM kegiatan
    WHERE user_id = :uid AND tanggal = :tanggal
    """
)

_QUERY_KATEGORI = text(
    """
    SELECT COALESCE(c.nama, '-') AS kategori, SUM(k.nominal) AS total
    FROM kegiatan k
    LEFT JOIN kategori c ON c.id = k.kategori_id
    WHERE k.user_id = :uid AND k.tanggal = :tanggal
      AND k.tipe = 'pengeluaran'
    GROUP BY COALESCE(c.nama, '-')
    ORDER BY total DESC
    """
)

_QUERY_RENTANG = text(
    """
    SELECT tanggal,
           COUNT(*) AS jumlah,
           COALESCE(SUM(selesai), 0) AS selesai,
           COALESCE(SUM(CASE WHEN tipe = 'pemasukan' THEN nominal END), 0)
               AS pemasukan,
           COALESCE(SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal END), 0)
               AS pengeluaran
    FROM kegiatan
    WHERE user_id = :uid AND tanggal BETWEEN :mulai AND :sampai
    GROUP BY tanggal
    ORDER BY tanggal
    """
)


def _angka(baris, kunci: str) -> int:
    return int(baris[kunci] or 0)


def _tanggal_iso(nilai) -> str:
    """MySQL mengembalikan date; SQLite (untuk pengujian) mengembalikan str."""
    if hasattr(nilai, "isoformat"):
        return nilai.isoformat()  # type: ignore[no-any-return]
    return str(nilai)


def _ringkasan(baris) -> dict:
    pemasukan = _angka(baris, "pemasukan")
    pengeluaran = _angka(baris, "pengeluaran")
    return {
        "jumlah_kegiatan": _angka(baris, "jumlah"),
        "selesai": _angka(baris, "selesai"),
        "pemasukan": pemasukan,
        "pengeluaran": pengeluaran,
        "tabungan": pemasukan - pengeluaran,
    }


@router.get("/harian")
def laporan_harian(
    user: UserAktif,
    db: Session = Depends(get_db),
    tanggal: date = Query(..., examples=["2026-10-06"]),
):
    baris = (
        db.execute(_QUERY_HARIAN, {"uid": user.id, "tanggal": tanggal})
        .mappings()
        .one()
    )
    kategori = (
        db.execute(_QUERY_KATEGORI, {"uid": user.id, "tanggal": tanggal})
        .mappings()
        .all()
    )
    hasil = {"tanggal": tanggal.isoformat(), **_ringkasan(baris)}
    hasil["per_kategori"] = [
        {"kategori": r["kategori"], "total": int(r["total"] or 0)}
        for r in kategori
    ]
    return hasil


@router.get("/rentang")
def laporan_rentang(
    user: UserAktif,
    db: Session = Depends(get_db),
    mulai: date = Query(..., examples=["2026-10-01"]),
    sampai: date = Query(..., examples=["2026-10-07"]),
):
    if sampai < mulai:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "rentang terbalik: sampai harus >= mulai",
        )
    jumlah_hari = (sampai - mulai).days + 1
    if jumlah_hari > 31:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "rentang maksimal 31 hari",
        )

    baris = (
        db.execute(
            _QUERY_RENTANG,
            {"uid": user.id, "mulai": mulai, "sampai": sampai},
        )
        .mappings()
        .all()
    )
    per_tanggal = {_tanggal_iso(r["tanggal"]): r for r in baris}

    hari = []
    for i in range(jumlah_hari):
        t = mulai + timedelta(days=i)
        kunci = t.isoformat()
        if kunci in per_tanggal:
            hari.append({"tanggal": kunci, **_ringkasan(per_tanggal[kunci])})
        else:
            hari.append(
                {
                    "tanggal": kunci,
                    "jumlah_kegiatan": 0,
                    "selesai": 0,
                    "pemasukan": 0,
                    "pengeluaran": 0,
                    "tabungan": 0,
                }
            )

    return {
        "mulai": mulai.isoformat(),
        "sampai": sampai.isoformat(),
        "jumlah_hari": jumlah_hari,
        "hari": hari,
    }


@router.get("/bulanan")
def laporan_bulanan(
    user: UserAktif,
    db: Session = Depends(get_db),
    tahun: int = Query(..., ge=2000, le=2100),
    bulan: int = Query(..., ge=1, le=12),
):
    """Tugas Pertemuan 13: total sebulan dan hari target tercapai."""
    awal = date(tahun, bulan, 1)
    akhir = date(tahun, bulan, calendar.monthrange(tahun, bulan)[1])

    baris = (
        db.execute(
            _QUERY_RENTANG,
            {"uid": user.id, "mulai": awal, "sampai": akhir},
        )
        .mappings()
        .all()
    )
    ringkasan = _ringkasan(
        {
            "jumlah": sum(_angka(r, "jumlah") for r in baris),
            "selesai": sum(_angka(r, "selesai") for r in baris),
            "pemasukan": sum(_angka(r, "pemasukan") for r in baris),
            "pengeluaran": sum(_angka(r, "pengeluaran") for r in baris),
        }
    )

    kategori = (
        db.execute(
            text(
                """
                SELECT COALESCE(c.nama, '-') AS kategori,
                       SUM(k.nominal) AS total
                FROM kegiatan k
                LEFT JOIN kategori c ON c.id = k.kategori_id
                WHERE k.user_id = :uid AND k.tanggal BETWEEN :mulai AND :sampai
                  AND k.tipe = 'pengeluaran'
                GROUP BY COALESCE(c.nama, '-')
                ORDER BY total DESC
                """
            ),
            {"uid": user.id, "mulai": awal, "sampai": akhir},
        )
        .mappings()
        .all()
    )

    per_hari = {_tanggal_iso(r["tanggal"]): r for r in baris}
    batas = min(akhir, date.today())
    tercapai = 0
    if batas >= awal:
        for i in range((batas - awal).days + 1):
            t = awal + timedelta(days=i)
            r = per_hari.get(t.isoformat())
            tabungan = 0
            if r is not None:
                tabungan = _angka(r, "pemasukan") - _angka(r, "pengeluaran")
            if tabungan >= user.target_harian:
                tercapai += 1

    return {
        "tahun": tahun,
        "bulan": bulan,
        **ringkasan,
        "per_kategori": [
            {"kategori": r["kategori"], "total": int(r["total"] or 0)}
            for r in kategori
        ],
        "jumlah_hari": calendar.monthrange(tahun, bulan)[1],
        "hari_target_tercapai": tercapai,
    }


@router.get("/ekspor.csv")
def ekspor_csv(
    user: UserAktif,
    db: Session = Depends(get_db),
    mulai: date = Query(...),
    sampai: date = Query(...),
):
    """Tugas Pertemuan 13: unduh kegiatan pengguna sebagai CSV."""
    if sampai < mulai:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "rentang terbalik: sampai harus >= mulai",
        )
    if (sampai - mulai).days + 1 > 366:
        raise HTTPException(
            status.HTTP_400_BAD_REQUEST,
            "rentang maksimal 366 hari",
        )

    rows = (
        db.execute(
            text(
                """
                SELECT k.tanggal, k.judul, k.tipe,
                       COALESCE(c.nama, '-') AS kategori,
                       k.nominal, k.selesai
                FROM kegiatan k
                LEFT JOIN kategori c ON c.id = k.kategori_id
                WHERE k.user_id = :uid
                  AND k.tanggal BETWEEN :mulai AND :sampai
                ORDER BY k.tanggal, k.id
                """
            ),
            {"uid": user.id, "mulai": mulai, "sampai": sampai},
        )
        .mappings()
        .all()
    )

    buf = io.StringIO()
    tulis = csv.writer(buf)
    tulis.writerow(
        ["tanggal", "judul", "tipe", "kategori", "nominal", "selesai"]
    )
    for r in rows:
        tulis.writerow(
            [
                _tanggal_iso(r["tanggal"]),
                r["judul"],
                r["tipe"],
                r["kategori"],
                int(r["nominal"] or 0),
                "ya" if r["selesai"] else "tidak",
            ]
        )

    nama = f"kegiatan-{mulai.isoformat()}-{sampai.isoformat()}.csv"
    return Response(
        content=buf.getvalue(),
        media_type="text/csv; charset=utf-8",
        headers={
            "Content-Disposition": f'attachment; filename="{nama}"',
        },
    )
