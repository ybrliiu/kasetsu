# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use Time::Piece;

# Role の処理だけを確認するためのコマンド
package TestCommand {
  use Mouse;
  sub apply_effect { }
  with 'Kasetsu::UseCase::Game::Command::Role';
}

# プレイヤーは国1に所属し, 都市0(国1)に滞在している
my sub try_execute (%args) {
  my $player_dto = DTOFactory->create(players => {
    country_id => 1,
    town_index => 0,
    money      => 0,
    rice       => 0,
    ($args{player} // {})->%*,
  });

  TestCommand->new(
    player_command => DTOFactory->create(player_commands => {}),
    command        => CommandDTO->new(
      money_cost                   => 0,
      rice_cost                    => 0,
      requires_own_town_to_execute => 0,
      ($args{command} // {})->%*,
    ),
    player         => CommandExecutorPlayer->new(
      dto   => $player_dto,
      towns => [
        DTOFactory->create(towns => { index => 0, country_id => 1 }),
        DTOFactory->create(towns => { index => 1, country_id => 2 }),
      ],
    ),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 1 }),
      time      => Time::Piece->new(1767500000),
    ),
  )->try_execute();
}

subtest '実行条件のないコマンドは実行できる' => sub {
  is try_execute(), undef;
};

subtest '資金' => sub {
  my $command = { money_cost => 50 };
  is try_execute(command => $command, player => { money => 50 }), undef, '費用とちょうど同じなら実行できる';
  is try_execute(command => $command, player => { money => 49, rice => 100 }), '資金不足で実行できませんでした。';
};

subtest '米' => sub {
  my $command = { rice_cost => 50 };
  is try_execute(command => $command, player => { rice => 50 }), undef, '費用とちょうど同じなら実行できる';
  is try_execute(command => $command, player => { rice => 49, money => 100 }), '米不足で実行できませんでした。';
};

subtest '自国の都市でのみ実行できるコマンド' => sub {
  my $command = { requires_own_town_to_execute => 1 };
  is try_execute(command => $command, player => { town_index => 0 }), undef, '自国の都市なら実行できる';
  is try_execute(command => $command, player => { town_index => 1 }), '自国ではありません。', '他国の都市では実行できない';
};

subtest '自国の都市でなくても実行できるコマンド' => sub {
  is try_execute(player => { town_index => 1 }), undef;
};

subtest '全ての条件を満たせば実行できる' => sub {
  is try_execute(
    command => { money_cost => 50, rice_cost => 30, requires_own_town_to_execute => 1 },
    player  => { money => 50, rice => 30, town_index => 0 },
  ), undef;
};

done_testing;
