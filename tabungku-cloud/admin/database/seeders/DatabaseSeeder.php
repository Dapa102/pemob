<?php

namespace Database\Seeders;

use App\Models\Admin;
use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;

class DatabaseSeeder extends Seeder
{
    use WithoutModelEvents;

    /**
     * Membuat admin pertama dari environment. firstOrCreate membuat proses
     * ini aman dijalankan berulang setiap container dinyalakan.
     */
    public function run(): void
    {
        Admin::firstOrCreate(
            ['email' => env('ADMIN_EMAIL', 'admin@tabungku.test')],
            [
                'name' => 'Administrator',
                'password' => env('ADMIN_PASSWORD', 'admin12345'),
            ],
        );
    }
}
