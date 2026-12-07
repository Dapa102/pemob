<?php

namespace Tests\Feature;

use App\Filament\Resources\Pengumumen\Pages\ManagePengumumen;
use App\Models\Admin;
use App\Models\Pengumuman;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Schema;
use Livewire\Livewire;
use Tests\TestCase;

class PengumumanTest extends TestCase
{
    use RefreshDatabase;

    private Admin $admin;

    protected function setUp(): void
    {
        parent::setUp();

        Filament::setCurrentPanel(Filament::getPanel('admin'));
        Carbon::setTestNow('2026-10-07 10:00:00');

        if (! Schema::hasTable('pengumuman')) {
            Schema::create('pengumuman', function ($table): void {
                $table->id();
                $table->string('judul', 120);
                $table->string('isi', 1000);
                $table->date('mulai');
                $table->date('selesai');
                $table->timestamps();
            });
        }

        $this->admin = Admin::create([
            'name' => 'Administrator',
            'email' => 'admin@tabungku.test',
            'password' => 'admin12345',
        ]);
    }

    protected function tearDown(): void
    {
        Carbon::setTestNow();

        parent::tearDown();
    }

    private function pengumuman(
        string $judul,
        string $mulai,
        string $selesai
    ): Pengumuman {
        return Pengumuman::create([
            'judul' => $judul,
            'isi' => 'Isi pengumuman '.$judul,
            'mulai' => $mulai,
            'selesai' => $selesai,
        ]);
    }

    public function test_admin_dapat_membuat_pengumuman(): void
    {
        Livewire::actingAs($this->admin)
            ->test(ManagePengumumen::class)
            ->callAction('create', [
                'judul' => 'Pemeliharaan',
                'isi' => 'Server berhenti pukul 22.00.',
                'mulai' => '2026-10-07',
                'selesai' => '2026-10-14',
            ])
            ->assertHasNoFormErrors();

        $this->assertDatabaseHas('pengumuman', [
            'judul' => 'Pemeliharaan',
            'mulai' => '2026-10-07 00:00:00',
            'selesai' => '2026-10-14 00:00:00',
        ]);
    }

    public function test_selesai_tidak_boleh_sebelum_mulai(): void
    {
        Livewire::actingAs($this->admin)
            ->test(ManagePengumumen::class)
            ->callAction('create', [
                'judul' => 'Salah rentang',
                'isi' => 'Tanggal terbalik.',
                'mulai' => '2026-10-10',
                'selesai' => '2026-10-09',
            ])
            ->assertHasFormErrors(['selesai']);

        $this->assertDatabaseMissing('pengumuman', [
            'judul' => 'Salah rentang',
        ]);
    }

    public function test_status_dihitung_dari_rentang_tanggal(): void
    {
        $tayang = $this->pengumuman('Tayang', '2026-10-01', '2026-10-31');
        $terjadwal = $this->pengumuman('Terjadwal', '2026-11-01', '2026-11-30');
        $berakhir = $this->pengumuman('Berakhir', '2026-09-01', '2026-09-30');

        $this->assertSame('Tayang', $tayang->status());
        $this->assertSame('Terjadwal', $terjadwal->status());
        $this->assertSame('Berakhir', $berakhir->status());
    }

    public function test_filter_status_menyaring_tabel(): void
    {
        $tayang = $this->pengumuman('Tayang', '2026-10-01', '2026-10-31');
        $terjadwal = $this->pengumuman('Terjadwal', '2026-11-01', '2026-11-30');
        $berakhir = $this->pengumuman('Berakhir', '2026-09-01', '2026-09-30');

        Livewire::actingAs($this->admin)
            ->test(ManagePengumumen::class)
            ->assertCanSeeTableRecords([$tayang, $terjadwal, $berakhir])
            ->filterTable('status', 'tayang')
            ->assertCanSeeTableRecords([$tayang])
            ->assertCanNotSeeTableRecords([$terjadwal, $berakhir]);

        Livewire::actingAs($this->admin)
            ->test(ManagePengumumen::class)
            ->filterTable('status', 'terjadwal')
            ->assertCanSeeTableRecords([$terjadwal])
            ->assertCanNotSeeTableRecords([$tayang, $berakhir]);

        Livewire::actingAs($this->admin)
            ->test(ManagePengumumen::class)
            ->filterTable('status', 'berakhir')
            ->assertCanSeeTableRecords([$berakhir])
            ->assertCanNotSeeTableRecords([$tayang, $terjadwal]);
    }

    public function test_pengumuman_dapat_diubah_dan_dihapus(): void
    {
        $p = $this->pengumuman('Lama', '2026-10-01', '2026-10-31');

        Livewire::actingAs($this->admin)
            ->test(ManagePengumumen::class)
            ->callTableAction('edit', $p, [
                'judul' => 'Baru',
                'isi' => 'Isi baru.',
                'mulai' => '2026-10-02',
                'selesai' => '2026-10-20',
            ])
            ->assertHasNoFormErrors();

        $this->assertDatabaseHas('pengumuman', [
            'id' => $p->id,
            'judul' => 'Baru',
            'selesai' => '2026-10-20 00:00:00',
        ]);

        Livewire::actingAs($this->admin)
            ->test(ManagePengumumen::class)
            ->callTableAction('delete', $p)
            ->assertHasNoErrors();

        $this->assertDatabaseMissing('pengumuman', ['id' => $p->id]);
    }
}
