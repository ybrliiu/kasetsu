# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::TrainSoldiers';
use Time::Piece;

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

# 上昇量は int( 統率力 / 6 + rand( 統率力 / 6 ) )
# 統率力 = 6 のときは int( 1 + rand(1) ) なので, 乱数によらず必ず 1 になる
my sub create_command (%player_params) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id               => 'player',
    leadership       => 6,
    soldier_training => 50,
    contribution     => 100,
    %player_params,
  });

  TrainSoldiers->new(
    player_command => DTOFactory->create(player_commands => {}),
    command        => CommandDTO->new(id => 11),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 1 }),
      time      => Time::Piece->new(1767500000),
    ),
  );
}

subtest '訓練度, 貢献値, 統率力の経験値が上がり, ログが残る' => sub {
  my $command = create_command();

  $command->apply_effect();

  my $player = $command->player;
  is $player->soldier_training, 51, '訓練度が上がる';
  is $player->contribution, 115, '貢献値が15上がる';
  is $player->abilities, object {
    call force      => object { call exp => 0 };
    call intellect  => object { call exp => 0 };
    call leadership => object { call exp => 1 };
    call popular    => object { call exp => 0 };
  }, '統率力の経験値だけが1上がる';
  is \@log_messages, ['兵士の訓練度が<font color=red>51</font>になりました。'], 'ログには訓練後の値が残る';
};

subtest '上昇量は乱数で変動する' => sub {
  srand(1);

  # int( 10 + rand(10) )
  my %is_appeared;
  for (1 .. 500) {
    my $command = create_command(leadership => 60, soldier_training => 0);
    $command->apply_effect();
    $is_appeared{ $command->player->soldier_training } = 1;
  }

  is [ sort { $a <=> $b } keys %is_appeared ], [ 10 .. 19 ];
};

subtest '訓練度は最大値を超えない' => sub {
  my $command = create_command(leadership => 60, soldier_training => 99);

  $command->apply_effect();

  is $command->player->soldier_training, 100;
  is \@log_messages, ['兵士の訓練度が<font color=red>100</font>になりました。'];
};

subtest '訓練度が最大でも貢献値と統率力の経験値は上がる' => sub {
  my $command = create_command(soldier_training => 100);

  $command->apply_effect();

  my $player = $command->player;
  is $player->soldier_training, 100;
  is $player->contribution, 115;
  is $player->abilities->leadership->exp, 1;
};

done_testing;
