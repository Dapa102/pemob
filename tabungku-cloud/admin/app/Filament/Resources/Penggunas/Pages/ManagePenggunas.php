<?php

namespace App\Filament\Resources\Penggunas\Pages;

use App\Filament\Resources\Penggunas\PenggunaResource;
use Filament\Resources\Pages\ManageRecords;

class ManagePenggunas extends ManageRecords
{
    protected static string $resource = PenggunaResource::class;

    /** Tidak ada tombol tambah: akun mobile dibuat lewat aplikasi. */
    protected function getHeaderActions(): array
    {
        return [];
    }
}
