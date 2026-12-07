<?php

namespace App\Filament\Resources\Kegiatans\Pages;

use App\Filament\Resources\Kegiatans\KegiatanResource;
use Filament\Actions\Action;
use Filament\Resources\Pages\ManageRecords;
use Filament\Support\Icons\Heroicon;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ManageKegiatans extends ManageRecords
{
    protected static string $resource = KegiatanResource::class;

    protected function getHeaderActions(): array
    {
        return [
            Action::make('eksporCsv')
                ->label('Ekspor CSV')
                ->icon(Heroicon::OutlinedArrowDownTray)
                ->action(fn (): StreamedResponse => $this->eksporCsv()),
        ];
    }

    /**
     * Mengekspor baris yang sedang tampil setelah filter dan pencarian
     * diterapkan, bukan seluruh tabel.
     */
    public function eksporCsv(): StreamedResponse
    {
        $query = $this->getFilteredSortedTableQuery()
            ->with(['pengguna', 'kategori']);
        $nama = 'kegiatan-'.now()->format('Ymd-His').'.csv';

        return response()->streamDownload(function () use ($query): void {
            $keluaran = fopen('php://output', 'w');
            fputcsv($keluaran, [
                'tanggal',
                'judul',
                'tipe',
                'kategori',
                'nominal',
                'selesai',
                'pengguna',
            ]);
            $query->chunk(500, function ($baris) use ($keluaran): void {
                foreach ($baris as $kegiatan) {
                    fputcsv($keluaran, [
                        $kegiatan->tanggal?->toDateString(),
                        $kegiatan->judul,
                        $kegiatan->tipe,
                        $kegiatan->kategori?->nama ?? '-',
                        $kegiatan->nominal,
                        $kegiatan->selesai ? 'ya' : 'tidak',
                        $kegiatan->pengguna?->nama,
                    ]);
                }
            });
            fclose($keluaran);
        }, $nama, ['Content-Type' => 'text/csv; charset=UTF-8']);
    }
}
