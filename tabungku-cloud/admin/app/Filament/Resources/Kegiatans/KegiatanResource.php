<?php

namespace App\Filament\Resources\Kegiatans;

use App\Filament\Resources\Kegiatans\Pages\ManageKegiatans;
use App\Models\Kegiatan;
use BackedEnum;
use Filament\Actions\DeleteAction;
use Filament\Actions\ViewAction;
use Filament\Forms\Components\DatePicker;
use Filament\Infolists\Components\IconEntry;
use Filament\Infolists\Components\ImageEntry;
use Filament\Infolists\Components\TextEntry;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\IconColumn;
use Filament\Tables\Columns\ImageColumn;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\Filter;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;
use Illuminate\Database\Eloquent\Model;

class KegiatanResource extends Resource
{
    protected static ?string $model = Kegiatan::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedBanknotes;

    protected static ?string $recordTitleAttribute = 'judul';

    protected static ?string $modelLabel = 'kegiatan';

    protected static ?string $pluralModelLabel = 'kegiatan';

    protected static ?int $navigationSort = 3;

    public const TIPE = [
        'tanpa' => 'Tanpa uang',
        'pemasukan' => 'Pemasukan',
        'pengeluaran' => 'Pengeluaran',
    ];

    /** Kegiatan dibuat dari aplikasi mobile, bukan dari dashboard. */
    public static function canCreate(): bool
    {
        return false;
    }

    public static function canEdit(Model $record): bool
    {
        return false;
    }

    public static function infolist(Schema $schema): Schema
    {
        return $schema->components([
            TextEntry::make('judul')->label('Judul'),
            TextEntry::make('tanggal')->date('d M Y'),
            TextEntry::make('pengguna.nama')->label('Pengguna'),
            TextEntry::make('tipe')
                ->badge()
                ->formatStateUsing(fn (string $state): string => self::TIPE[$state] ?? $state)
                ->color(fn (string $state): string => match ($state) {
                    'pemasukan' => 'success',
                    'pengeluaran' => 'danger',
                    default => 'gray',
                }),
            TextEntry::make('nominal')
                ->money('IDR', locale: 'id', decimalPlaces: 0),
            TextEntry::make('kategori.nama')
                ->label('Kategori')
                ->placeholder('-'),
            IconEntry::make('selesai')->boolean(),
            TextEntry::make('created_at')->label('Dibuat')->dateTime('d M Y H:i'),
            ImageEntry::make('bukti')
                ->label('Bukti struk')
                ->state(fn (Kegiatan $record): ?string => $record->buktiUrl())
                ->height(320)
                ->visible(fn (Kegiatan $record): bool => filled($record->bukti)),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('judul')
            ->defaultSort('tanggal', 'desc')
            ->columns([
                TextColumn::make('tanggal')
                    ->date('d M Y')
                    ->sortable(),
                TextColumn::make('judul')->searchable(),
                TextColumn::make('pengguna.nama')
                    ->label('Pengguna')
                    ->searchable(),
                TextColumn::make('tipe')
                    ->badge()
                    ->formatStateUsing(fn (string $state): string => self::TIPE[$state] ?? $state)
                    ->color(fn (string $state): string => match ($state) {
                        'pemasukan' => 'success',
                        'pengeluaran' => 'danger',
                        default => 'gray',
                    }),
                TextColumn::make('nominal')
                    ->money('IDR', locale: 'id', decimalPlaces: 0)
                    ->sortable(),
                TextColumn::make('kategori.nama')
                    ->label('Kategori')
                    ->placeholder('-'),
                IconColumn::make('selesai')->boolean(),
                ImageColumn::make('bukti')
                    ->label('Bukti')
                    ->state(fn (Kegiatan $record): ?string => $record->buktiUrl())
                    ->imageHeight(40)
                    ->openUrlInNewTab(),
            ])
            ->filters([
                SelectFilter::make('tipe')
                    ->label('Jenis')
                    ->options(self::TIPE),
                SelectFilter::make('kategori_id')
                    ->label('Kategori')
                    ->relationship('kategori', 'nama')
                    ->searchable()
                    ->preload(),
                SelectFilter::make('user_id')
                    ->label('Pengguna')
                    ->relationship('pengguna', 'nama')
                    ->searchable()
                    ->preload(),
                Filter::make('tanggal')
                    ->form([
                        DatePicker::make('mulai')->label('Dari tanggal'),
                        DatePicker::make('sampai')->label('Sampai tanggal'),
                    ])
                    ->query(
                        fn (Builder $query, array $data): Builder => $query
                            ->when(
                                $data['mulai'] ?? null,
                                fn (Builder $q, string $tanggal): Builder => $q
                                    ->whereDate('tanggal', '>=', $tanggal)
                            )
                            ->when(
                                $data['sampai'] ?? null,
                                fn (Builder $q, string $tanggal): Builder => $q
                                    ->whereDate('tanggal', '<=', $tanggal)
                            )
                    )
                    ->indicateUsing(function (array $data): array {
                        $indikator = [];
                        if ($data['mulai'] ?? null) {
                            $indikator[] = 'Dari '.$data['mulai'];
                        }
                        if ($data['sampai'] ?? null) {
                            $indikator[] = 'Sampai '.$data['sampai'];
                        }

                        return $indikator;
                    }),
            ])
            ->recordActions([
                ViewAction::make(),
                DeleteAction::make(),
            ]);
    }

    public static function getEloquentQuery(): Builder
    {
        return parent::getEloquentQuery()->with(['pengguna', 'kategori']);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManageKegiatans::route('/'),
        ];
    }
}
