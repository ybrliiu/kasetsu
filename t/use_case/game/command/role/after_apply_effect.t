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

# 金100, 米200 を持つプレイヤーで実行し, 実行後のプレイヤーを返す
my sub after_apply_effect (%costs) {
  my $player_dto = DTOFactory->create(players => { money => 100, rice => 200 });

  TestCommand->new(
    player_command => DTOFactory->create(player_commands => {}),
    command        => CommandDTO->new(money_cost => 0, rice_cost => 0, %costs),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 1 }),
      time      => Time::Piece->new(1767500000),
    ),
  )->after_apply_effect();

  $player_dto;
}

subtest '費用のないコマンドでは金も米も減らない' => sub {
  is after_apply_effect(), object {
    call money => 100;
    call rice  => 200;
  };
};

subtest '金の費用だけ金が減る' => sub {
  is after_apply_effect(money_cost => 30), object {
    call money => 70;
    call rice  => 200;
  };
};

subtest '米の費用だけ米が減る' => sub {
  is after_apply_effect(rice_cost => 50), object {
    call money => 100;
    call rice  => 150;
  };
};

subtest '金と米の両方の費用がかかる' => sub {
  is after_apply_effect(money_cost => 100, rice_cost => 200), object {
    call money => 0;
    call rice  => 0;
  };
};

done_testing;
