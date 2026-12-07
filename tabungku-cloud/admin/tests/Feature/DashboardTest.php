<?php

namespace Tests\Feature;

use App\Filament\Resources\Kategoris\Pages\ManageKategoris;
use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use App\Filament\Resources\Penggunas\Pages\ManagePenggunas;
use App\Filament\Widgets\ArusKasHarian;
use App\Filament\Widgets\PengeluaranPerKategori;
use App\Filament\Widgets\StatistikRingkas;
use App\Models\Admin;
use App\Models\Kategori;
use App\Models\Kegiatan;
use App\Models\Pengguna;
use Filament\Facades\Filament;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Illuminate\Support\Carbon;
use Illuminate\Support\Facades\Schema;
use Livewire\Livewire;
use Tests\TestCase;

class DashboardTest extends TestCase
{
    use RefreshDatabase;

    private Admin $admin;

    protected function setUp(): void
    {
        parent::setUp();

        $this->buatTabelDomain();
        Filament::setCurrentPanel(Filament::getPanel('admin'));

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

    /**
     * Tabel domain dimiliki Alembic/FastAPI sehingga bukan migrasi Laravel.
     * Untuk pengujian, skema minimum dibuat langsung di SQLite memori.
     */
    private function buatTabelDomain(): void
    {
        if (! Schema::hasTable('users')) {
            Schema::create('users', function ($table): void {
                $table->id();
                $table->string('nama', 100);
                $table->string('email', 150)->unique();
                $table->string('password_hash', 255);
                $table->integer('target_harian')->default(20000);
                $table->boolean('aktif')->default(true);
                $table->timestamp('created_at')->nullable();
            });
        }

        if (! Schema::hasTable('kategori')) {
            Schema::create('kategori', function ($table): void {
                $table->id();
                $table->string('nama', 30)->unique();
                $table->integer('urutan')->default(0);
                $table->boolean('aktif')->default(true);
                $table->timestamps();
            });
        }

        if (! Schema::hasTable('kegiatan')) {
            Schema::create('kegiatan', function ($table): void {
                $table->id();
                $table->foreignId('user_id')->constrained('users')->cascadeOnDelete();
                $table->string('judul', 100);
                $table->date('tanggal');
                $table->boolean('selesai')->default(false);
                $table->string('tipe', 20)->default('tanpa');
                $table->integer('nominal')->default(0);
                $table->foreignId('kategori_id')->nullable()
                    ->constrained('kategori')->restrictOnDelete();
                $table->string('bukti', 255)->nullable();
                $table->timestamps();
            });
        }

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
    }

    private function pengguna(array $atribut = []): Pengguna
    {
        return Pengguna::forceCreate(array_merge([
            'nama' => 'Budi',
            'email' => 'budi@contoh.id',
            'password_hash' => 'x',
            'target_harian' => 20000,
            'aktif' => true,
        ], $atribut));
    }

    private function kategori(string $nama = 'Makan', array $atribut = []): Kategori
    {
        return Kategori::create(array_merge([
            'nama' => $nama,
            'urutan' => 1,
            'aktif' => true,
        ], $atribut));
    }

    private function kegiatan(
        Pengguna $pengguna,
        Kategori $kategori,
        array $atribut = []
    ): Kegiatan {
        return Kegiatan::create(array_merge([
            'user_id' => $pengguna->id,
            'judul' => 'Makan siang',
            'tanggal' => '2026-10-05',
            'selesai' => false,
            'tipe' => 'pengeluaran',
            'nominal' => 15000,
            'kategori_id' => $kategori->id,
        ], $atribut));
    }

    public function test_dashboard_butuh_login_admin(): void
    {
        $this->get('/')->assertRedirect('/admin');
        $this->get('/admin')->assertRedirect('/admin/login');
        $this->get('/admin/login')->assertOk();
    }

    public function test_admin_dapat_membuka_dashboard(): void
    {
        $this->actingAs($this->admin)
            ->get('/admin')
            ->assertOk()
            ->assertSee('TabungKu Admin');
    }

    public function test_kategori_dibuat_diubah_dan_dinonaktifkan(): void
    {
        Livewire::actingAs($this->admin)
            ->test(ManageKategoris::class)
            ->callAction('create', [
                'nama' => 'Kos',
                'urutan' => 6,
                'aktif' => true,
            ])
            ->assertHasNoFormErrors();

        $this->assertDatabaseHas('kategori', [
            'nama' => 'Kos',
            'urutan' => 6,
            'aktif' => true,
        ]);

        $kos = Kategori::where('nama', 'Kos')->firstOrFail();

        Livewire::actingAs($this->admin)
            ->test(ManageKategoris::class)
            ->callTableAction('edit', $kos, [
                'nama' => 'Kos & Internet',
                'urutan' => 7,
                'aktif' => true,
            ])
            ->assertHasNoFormErrors();

        $this->assertDatabaseHas('kategori', [
            'id' => $kos->id,
            'nama' => 'Kos & Internet',
            'urutan' => 7,
        ]);
    }

    public function test_kategori_terpakai_tidak_bisa_dihapus(): void
    {
        $pengguna = $this->pengguna();
        $makan = $this->kategori('Makan');
        $this->kegiatan($pengguna, $makan);

        Livewire::actingAs($this->admin)
            ->test(ManageKategoris::class)
            ->assertTableActionHidden('delete', $makan);
    }

    public function test_pengguna_dinonaktifkan_lewat_saklar(): void
    {
        $pengguna = $this->pengguna();

        Livewire::actingAs($this->admin)
            ->test(ManagePenggunas::class)
            ->assertSuccessful()
            ->call(
                'updateTableColumnState',
                'aktif',
                $pengguna->getKey(),
                false
            )
            ->assertHasNoErrors();

        $this->assertDatabaseHas('users', [
            'id' => $pengguna->id,
            'aktif' => false,
        ]);
    }

    public function test_kegiatan_difilter_dan_diekspor_csv(): void
    {
        Carbon::setTestNow('2026-10-07 10:00:00');

        $pengguna = $this->pengguna();
        $makan = $this->kategori('Makan');
        $belajar = $this->kategori('Belajar', ['urutan' => 2]);

        $keluar = $this->kegiatan($pengguna, $makan);
        $masuk = $this->kegiatan($pengguna, $belajar, [
            'judul' => 'Freelance',
            'tipe' => 'pemasukan',
            'nominal' => 50000,
            'kategori_id' => null,
        ]);

        $komponen = Livewire::actingAs($this->admin)
            ->test(ManageKegiatans::class)
            ->assertCanSeeTableRecords([$keluar, $masuk])
            ->filterTable('tipe', 'pemasukan')
            ->assertCanSeeTableRecords([$masuk])
            ->assertCanNotSeeTableRecords([$keluar]);

        $komponen->callAction('eksporCsv')
            ->assertFileDownloaded(
                'kegiatan-20261007-100000.csv',
                null,
                'text/csv; charset=UTF-8'
            );
    }

    public function test_pencarian_kegiatan_dan_filter_pengguna(): void
    {
        $budi = $this->pengguna();
        $siti = $this->pengguna([
            'nama' => 'Siti',
            'email' => 'siti@contoh.id',
        ]);
        $makan = $this->kategori();

        $milikBudi = $this->kegiatan($budi, $makan, ['judul' => 'Bakso']);
        $milikSiti = $this->kegiatan($siti, $makan, ['judul' => 'Soto']);

        Livewire::actingAs($this->admin)
            ->test(ManageKegiatans::class)
            ->searchTable('Bakso')
            ->assertCanSeeTableRecords([$milikBudi])
            ->assertCanNotSeeTableRecords([$milikSiti]);

        Livewire::actingAs($this->admin)
            ->test(ManageKegiatans::class)
            ->filterTable('user_id', $siti->id)
            ->assertCanSeeTableRecords([$milikSiti])
            ->assertCanNotSeeTableRecords([$milikBudi]);
    }

    public function test_widget_statistik_dan_grafik_tampil(): void
    {
        $pengguna = $this->pengguna();
        $makan = $this->kategori();
        $this->kegiatan($pengguna, $makan);

        Livewire::actingAs($this->admin)
            ->test(StatistikRingkas::class)
            ->assertSuccessful();

        Livewire::actingAs($this->admin)
            ->test(PengeluaranPerKategori::class)
            ->assertSuccessful()
            ->set('filter', '7')
            ->assertSuccessful();

        Livewire::actingAs($this->admin)
            ->test(ArusKasHarian::class)
            ->assertSuccessful();
    }

    public function test_pengguna_dan_kegiatan_tidak_bisa_dibuat_dari_dashboard(): void
    {
        $this->assertFalse(
            \App\Filament\Resources\Penggunas\PenggunaResource::canCreate()
        );
        $this->assertFalse(
            \App\Filament\Resources\Kegiatans\KegiatanResource::canCreate()
        );
    }
}
