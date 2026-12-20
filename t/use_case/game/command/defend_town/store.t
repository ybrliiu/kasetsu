use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::DefendTown';

use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date towns town_defenders )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $town_defenders_file = $db->get_collection('town_defenders');

my $player_dto = DTOFactory->create(players => +{ id => 1 });
my $command = DefendTown->new(
  player_command => DTOFactory->create(player_commands => +{}),
  command        => CommandDTO->new(id => 12, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
  player         => CommandExecutorPlayer->new(dto => $player_dto, towns => [ DTOFactory->create(towns => { index => 2, name => '洛陽' }) ]),
  player_logger  => PlayerLogger->new(
    player    => $player_dto,
    game_date => DTOFactory->create(game_date => { month => 3 }),
    time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
  ),
  town_defenders_file => $town_defenders_file,
  town_defenders      => [ DTOFactory->create(town_defenders => { player_id => $player_dto->id }) ],
);

$command->store();
is $town_defenders_file->fetch_all_rows(), array {
  item object { call player_id => $player_dto->id };
  end;
}, '$self->town_defenders_file の内容が保存されている';

done_testing;
