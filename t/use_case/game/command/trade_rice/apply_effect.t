# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::TradeRice';
use Time::Piece;

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

my sub create_command (%args) {
  @log_messages = ();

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
  my $command = create_command(player_command => { extra_1 => 0 });

  $command->apply_effect();

  my $player = $command->player;
  is $player->money, 9000;
  is $player->rice, 10750, '( 2 - 相場 ) * 支払う金 だけ米が増える';
  is \@log_messages, ['【商人】:金1000を支払って750の米を買いました。'];
};

subtest '米を売る' => sub {
  my $command = create_command(player_command => { extra_1 => 1 });

  $command->apply_effect();

  my $player = $command->player;
  is $player->rice, 9000;
  is $player->money, 11250, '相場 * 売る米 だけ金が増える';
  is \@log_messages, ['【商人】:1000の米を売って1250の金を買いました。'];
};

subtest '小数点以下は切り捨てる' => sub {
  my $buy = create_command(player_command => { extra_1 => 0, extra_3 => 3 });
  $buy->apply_effect();
  is $buy->player->rice, 10002, 'int( 0.75 * 3 ) = 2';

  my $sell = create_command(player_command => { extra_1 => 1, extra_3 => 3 });
  $sell->apply_effect();
  is $sell->player->money, 10003, 'int( 1.25 * 3 ) = 3';
};

subtest '一度に取引できるのは3000まで' => sub {
  my $buy = create_command(player_command => { extra_1 => 0, extra_3 => 5000 });
  $buy->apply_effect();
  is $buy->player->money, 7000;

  my $sell = create_command(player_command => { extra_1 => 1, extra_3 => 5000 });
  $sell->apply_effect();
  is $sell->player->rice, 7000;
};

subtest '知力の経験値だけが1上がる' => sub {
  for my $type (0, 1) {
    my $command = create_command(player => { contribution => 100 }, player_command => { extra_1 => $type });

    $command->apply_effect();

    is $command->player->abilities, object {
      call force      => object { call exp => 0 };
      call intellect  => object { call exp => 1 };
      call leadership => object { call exp => 0 };
      call popular    => object { call exp => 0 };
    }, "extra_1 = $type";
    is $command->player->contribution, 100, '貢献値は上がらない';
  }
};

done_testing;
