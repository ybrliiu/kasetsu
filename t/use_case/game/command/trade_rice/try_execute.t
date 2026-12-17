# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::TradeRice';
use Time::Piece;

my sub create_command (%args) {
  my $player_dto = DTOFactory->create(players => {
    id    => 'player',
    money => 10000,
    rice  => 10000,
    ($args{player} // {})->%*,
  });

  TradeRice->new(
    player_command => DTOFactory->create(player_commands => {
      extra_1 => 0,    # 0: 金を払って米を買う, 1: 米を売って金を得る
      extra_2 => 1.25, # 米の相場
      extra_3 => 1000, # 支払う金, または売る米の量
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 19, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '米を買う' => sub {
  my %player_command = (extra_1 => 0);
  is create_command(player_command => \%player_command, player => { money => 1000, rice => 0 })->try_execute(), undef,
    '支払う金とちょうど同じだけ持っていれば買える';
  is create_command(player_command => \%player_command, player => { money => 999 })->try_execute(),
    '【商人】：所持金がたりません。';
};

subtest '米を売る' => sub {
  my %player_command = (extra_1 => 1);
  is create_command(player_command => \%player_command, player => { rice => 1000, money => 0 })->try_execute(), undef,
    '売る米とちょうど同じだけ持っていれば売れる';
  is create_command(player_command => \%player_command, player => { rice => 999 })->try_execute(),
    '【商人】：米がたりません。';
};

subtest '一度に取引できる量を超えた分は無視する' => sub {
  for my $type (0, 1) {
    my $command = create_command(
      player_command => { extra_1 => $type, extra_3 => 5000 },
      player         => { money => 3000, rice => 3000 },
    );
    is $command->try_execute(), undef, "extra_1 = $type";
  }
};

done_testing;
