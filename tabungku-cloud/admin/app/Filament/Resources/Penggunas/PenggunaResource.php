<?php

namespace App\Filament\Resources\Penggunas;

use App\Filament\Resources\Penggunas\Pages\ManagePenggunas;
use App\Models\Pengguna;
use BackedEnum;
use Filament\Actions\EditAction;
use Filament\Forms\Components\TextInput;
use Filament\Forms\Components\Toggle;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Columns\ToggleColumn;
use Filament\Tables\Filters\TernaryFilter;
use Filament\Tables\Table;

class PenggunaResource extends Resource
{
    protected static ?string $model = Pengguna::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedUsers;

    protected static ?string $recordTitleAttribute = 'nama';

    protected static ?string $modelLabel = 'pengguna';

    protected static ?string $pluralModelLabel = 'pengguna';

    protected static ?int $navigationSort = 2;

    /** Akun mobile hanya dibuat dari aplikasi, bukan dari dashboard. */
    public static function canCreate(): bool
    {
        return false;
    }

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('nama')->required()->maxLength(100),
            // Email adalah identitas login; tidak diubah dari dashboard.
            TextInput::make('email')
                ->email()
                ->disabled()
                ->dehydrated(false),
            TextInput::make('target_harian')
                ->label('Target harian (Rp)')
                ->numeric()
                ->minValue(0)
                ->maxValue(10_000_000)
                ->required(),
            Toggle::make('aktif')
                ->helperText(
                    'Nonaktif: pengguna tidak dapat login dan request dibalas 403.'
                ),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('nama')
            ->defaultSort('created_at', 'desc')
            ->columns([
                TextColumn::make('nama')->searchable(),
                TextColumn::make('email')->searchable(),
                TextColumn::make('target_harian')
                    ->label('Target/hari')
                    ->money('IDR', locale: 'id', decimalPlaces: 0)
                    ->sortable(),
                TextColumn::make('kegiatan_count')
                    ->counts('kegiatan')
                    ->label('Kegiatan')
                    ->suffix(' kegiatan'),
                TextColumn::make('kegiatan_sum_nominal')
                    ->sum('kegiatan', 'nominal')
                    ->label('Total nominal')
                    ->money('IDR', locale: 'id', decimalPlaces: 0),
                ToggleColumn::make('aktif'),
                TextColumn::make('created_at')
                    ->label('Daftar')
                    ->date('d M Y')
                    ->sortable(),
            ])
            ->filters([
                TernaryFilter::make('aktif')
                    ->label('Status akun')
                    ->trueLabel('Aktif')
                    ->falseLabel('Nonaktif'),
            ])
            ->recordActions([
                EditAction::make(),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManagePenggunas::route('/'),
        ];
    }
}
