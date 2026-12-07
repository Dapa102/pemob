<?php

namespace App\Filament\Widgets;

use App\Models\Kegiatan;
use Filament\Widgets\ChartWidget;
use Illuminate\Support\Carbon;

class ArusKasHarian extends ChartWidget
{
    protected static ?int $sort = 2;

    protected ?string $heading = 'Arus kas 14 hari terakhir';

    protected function getType(): string
    {
        return 'line';
    }

    protected function getData(): array
    {
        $mulai = today()->subDays(13);
        $tanggal = collect(range(0, 13))
            ->map(fn (int $i): string => $mulai->copy()->addDays($i)->toDateString());

        $baris = Kegiatan::query()
            ->whereBetween('tanggal', [$mulai, today()])
            ->whereIn('tipe', ['pemasukan', 'pengeluaran'])
            ->selectRaw(
                "tanggal,
                 SUM(CASE WHEN tipe = 'pemasukan' THEN nominal ELSE 0 END) AS masuk,
                 SUM(CASE WHEN tipe = 'pengeluaran' THEN nominal ELSE 0 END) AS keluar"
            )
            ->groupBy('tanggal')
            ->get()
            ->keyBy(fn ($r): string => Carbon::parse($r->tanggal)->toDateString());

        $masuk = $tanggal->map(
            fn (string $t): int => (int) ($baris->get($t)?->masuk ?? 0)
        );
        $keluar = $tanggal->map(
            fn (string $t): int => (int) ($baris->get($t)?->keluar ?? 0)
        );

        return [
            'datasets' => [
                [
                    'label' => 'Pemasukan',
                    'data' => $masuk->all(),
                    'borderColor' => '#16a34a',
                    'backgroundColor' => 'rgba(22, 163, 74, 0.15)',
                    'fill' => false,
                    'tension' => 0.3,
                ],
                [
                    'label' => 'Pengeluaran',
                    'data' => $keluar->all(),
                    'borderColor' => '#dc2626',
                    'backgroundColor' => 'rgba(220, 38, 38, 0.15)',
                    'fill' => false,
                    'tension' => 0.3,
                ],
            ],
            'labels' => $tanggal
                ->map(fn (string $t): string => Carbon::parse($t)->format('d M'))
                ->all(),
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
