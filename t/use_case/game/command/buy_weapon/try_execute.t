# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::BuyWeapon';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date weapons )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# 今の武器の売値は int( 101 * 0.6 ) = 60
$db->get_collection('weapons')->store_all_rows([
  DTOFactory->create(weapons => { index => 0, name => '青銅の剣', price => 101 }),
  DTOFactory->create(weapons => { index => 1, name => '鉄の剣',   price => 202 }),
]);

my sub create_command (%args) {
  my $player_dto = DTOFactory->create(players => {
    id           => 'player',
    weapon_index => 0,
    money        => 1000,
    ($args{player} // {})->%*,
  });

  BuyWeapon->new(
    player_command => DTOFactory->create(player_commands => {
      extra_3 => 1, # 購入する武器の番号
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 22, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '所持金と今の武器の売値を合わせて足りれば購入できる' => sub {
  is create_command(player => { money => 142 })->try_execute(), undef, 'ちょうど同じなら購入できる';
  is create_command(player => { money => 141 })->try_execute(), '所持金がたりません。鉄の剣 金:202';
};

done_testing;
