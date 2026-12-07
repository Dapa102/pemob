<?php

namespace App\Filament\Resources\Pengumumen;

use App\Filament\Resources\Pengumumen\Pages\ManagePengumumen;
use App\Models\Pengumuman;
use BackedEnum;
use Filament\Actions\BulkActionGroup;
use Filament\Actions\DeleteAction;
use Filament\Actions\DeleteBulkAction;
use Filament\Actions\EditAction;
use Filament\Forms\Components\DatePicker;
use Filament\Forms\Components\Textarea;
use Filament\Forms\Components\TextInput;
use Filament\Resources\Resource;
use Filament\Schemas\Schema;
use Filament\Support\Icons\Heroicon;
use Filament\Tables\Columns\TextColumn;
use Filament\Tables\Filters\SelectFilter;
use Filament\Tables\Table;
use Illuminate\Database\Eloquent\Builder;

class PengumumanResource extends Resource
{
    protected static ?string $model = Pengumuman::class;

    protected static string|BackedEnum|null $navigationIcon = Heroicon::OutlinedMegaphone;

    protected static ?string $recordTitleAttribute = 'judul';

    protected static ?string $modelLabel = 'pengumuman';

    protected static ?string $pluralModelLabel = 'pengumuman';

    protected static ?int $navigationSort = 4;

    public static function form(Schema $schema): Schema
    {
        return $schema->components([
            TextInput::make('judul')
                ->required()
                ->maxLength(120),
            Textarea::make('isi')
                ->required()
                ->maxLength(1000)
                ->rows(4)
                ->columnSpanFull(),
            DatePicker::make('mulai')
                ->label('Mulai tayang')
                ->required()
                ->default(now()),
            DatePicker::make('selesai')
                ->label('Selesai tayang')
                ->required()
                ->afterOrEqual('mulai')
                ->default(now()->addWeek()),
        ]);
    }

    public static function table(Table $table): Table
    {
        return $table
            ->recordTitleAttribute('judul')
            ->defaultSort('mulai', 'desc')
            ->columns([
                TextColumn::make('judul')->searchable()->limit(50),
                TextColumn::make('mulai')->date('d M Y')->sortable(),
                TextColumn::make('selesai')->date('d M Y')->sortable(),
                TextColumn::make('status')
                    ->badge()
                    ->state(fn (Pengumuman $record): string => $record->status())
                    ->color(fn (string $state): string => match ($state) {
                        'Tayang' => 'success',
                        'Terjadwal' => 'warning',
                        default => 'gray',
                    }),
            ])
            ->filters([
                SelectFilter::make('status')
                    ->label('Status')
                    ->options([
                        'tayang' => 'Tayang',
                        'terjadwal' => 'Terjadwal',
                        'berakhir' => 'Berakhir',
                    ])
                    ->query(function (Builder $query, array $data): Builder {
                        $nilai = $data['value'] ?? null;
                        $hariIni = now()->toDateString();

                        return match ($nilai) {
                            'tayang' => $query
                                ->whereDate('mulai', '<=', $hariIni)
                                ->whereDate('selesai', '>=', $hariIni),
                            'terjadwal' => $query
                                ->whereDate('mulai', '>', $hariIni),
                            'berakhir' => $query
                                ->whereDate('selesai', '<', $hariIni),
                            default => $query,
                        };
                    }),
            ])
            ->recordActions([
                EditAction::make(),
                DeleteAction::make(),
            ])
            ->toolbarActions([
                BulkActionGroup::make([
                    DeleteBulkAction::make(),
                ]),
            ]);
    }

    public static function getPages(): array
    {
        return [
            'index' => ManagePengumumen::route('/'),
        ];
    }
}
