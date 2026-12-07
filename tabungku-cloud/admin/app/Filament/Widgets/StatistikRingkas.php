<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use App\Models\Pengguna;
use Filament\Widgets\StatsOverviewWidget;
use Filament\Widgets\StatsOverviewWidget\Stat;
use Illuminate\Support\Carbon;

class StatistikRingkas extends StatsOverviewWidget
{
    protected static ?int $sort = 1;

    protected ?string $heading = 'Ringkasan hari ini';

    protected function getStats(): array
    {
        $hariIni = today();
        $tujuhHari = collect(range(6, 0))
            ->map(
                fn (int $mundur): int => Kegiatan::query()
                    ->whereDate('tanggal', $hariIni->copy()->subDays($mundur))
                    ->count()
            )
            ->all();

        $penggunaAktif = Pengguna::query()->where('aktif', true)->count();
        $pendaftarHariIni = Pengguna::query()
            ->whereDate('created_at', $hariIni)
            ->count();

        $kegiatanHariIni = Kegiatan::query()
            ->whereDate('tanggal', $hariIni);
        $jumlahKegiatan = (clone $kegiatanHariIni)->count();
        $selesai = (clone $kegiatanHariIni)->where('selesai', true)->count();

        $pemasukan = (int) (clone $kegiatanHariIni)
            ->where('tipe', 'pemasukan')
            ->sum('nominal');
        $pengeluaran = (int) (clone $kegiatanHariIni)
            ->where('tipe', 'pengeluaran')
            ->sum('nominal');

        return [
            Stat::make('Pengguna aktif', number_format($penggunaAktif, 0, ',', '.'))
                ->description($pendaftarHariIni.' pendaftar hari ini')
                ->descriptionIcon('heroicon-m-user-plus')
                ->color('success'),
            Stat::make('Kegiatan hari ini', number_format($jumlahKegiatan, 0, ',', '.'))
                ->description($selesai.' selesai')
                ->chart($tujuhHari)
                ->color('info'),
            Stat::make('Pemasukan hari ini', 'Rp '.number_format($pemasukan, 0, ',', '.'))
                ->description('Semua pengguna')
                ->descriptionIcon('heroicon-m-arrow-trending-up')
                ->color('success'),
            Stat::make('Pengeluaran hari ini', 'Rp '.number_format($pengeluaran, 0, ',', '.'))
                ->description('Semua pengguna')
                ->descriptionIcon('heroicon-m-arrow-trending-down')
                ->color('danger'),
        ];
    }
}
