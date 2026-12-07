<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Attributes\Fillable;
use Illuminate\Database\Eloquent\Attributes\Table;
use Illuminate\Database\Eloquent\Model;

#[Table('pengumuman')]
#[Fillable(['judul', 'isi', 'mulai', 'selesai'])]
class Pengumuman extends Model
{
    protected function casts(): array
    {
        return ['mulai' => 'date', 'selesai' => 'date'];
    }

    /** Status tayang dihitung dari rentang tanggal, tanpa kolom tambahan. */
    public function status(): string
    {
        $hariIni = now()->toDateString();

        return match (true) {
            $this->mulai->toDateString() > $hariIni => 'Terjadwal',
            $this->selesai->toDateString() < $hariIni => 'Berakhir',
            default => 'Tayang',
        };
    }
}
