# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::DefendTown';
use Time::Piece;

my sub create_command (%args) {
  my $player_dto = DTOFactory->create(players => {
    id            => 'player',
    name          => '曹操',
    country_id    => 1,
    town_index    => 2,
    soldier_count => 1,
    ($args{player} // {})->%*,
  });

  DefendTown->new(
    player_command => DTOFactory->create(player_commands => {
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 12, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => [ DTOFactory->create(towns => { index => 2, name => '洛陽' }) ]),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '兵士がいれば守備につける' => sub {
  is create_command()->try_execute(), undef;
};

subtest '兵士がいなければ守備につけない' => sub {
  is create_command(player => { soldier_count => 0 })->try_execute(), '兵0では守備につけません。';
};

done_testing;
