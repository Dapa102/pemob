<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Filament\Widgets\ChartWidget;

class PengeluaranPerKategori extends ChartWidget
{
    protected static ?int $sort = 3;

    protected ?string $heading = 'Pengeluaran per kategori';

    public ?string $filter = '30';

    protected function getFilters(): ?array
    {
        return [
            '7' => '7 hari',
            '30' => '30 hari',
            '365' => '1 tahun',
        ];
    }

    protected function getType(): string
    {
        return 'doughnut';
    }

    protected function getData(): array
    {
        $hari = (int) ($this->filter ?? 30);
        $mulai = today()->subDays($hari - 1);

        $baris = Kegiatan::query()
            ->leftJoin('kategori', 'kategori.id', '=', 'kegiatan.kategori_id')
            ->where('kegiatan.tipe', 'pengeluaran')
            ->whereBetween('kegiatan.tanggal', [$mulai, today()])
            ->selectRaw(
                "COALESCE(kategori.nama, '-') AS nama_kategori,
                 SUM(kegiatan.nominal) AS total"
            )
            ->groupBy('nama_kategori')
            ->orderByDesc('total')
            ->get();

        return [
            'datasets' => [
                [
                    'label' => 'Pengeluaran',
                    'data' => $baris
                        ->map(fn ($r): int => (int) $r->total)
                        ->all(),
                    'backgroundColor' => [
                        '#0d9488',
                        '#0ea5e9',
                        '#f59e0b',
                        '#ef4444',
                        '#8b5cf6',
                        '#64748b',
                        '#84cc16',
                    ],
                ],
            ],
            'labels' => $baris->pluck('nama_kategori')->all(),
        ];
    }

    protected function getOptions(): array
    {
        return [
            'plugins' => [
                'legend' => ['position' => 'bottom'],
            ],
        ];
    }
}
