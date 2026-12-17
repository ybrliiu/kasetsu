# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::ReinforceWallDurability';
use Time::Piece;

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

# 上昇量は int( (知力 + 書物の威力) / 20 + rand( (知力 + 書物の威力) / 40 ) )
# 知力 + 書物の威力 = 40 のときは int( 2 + rand(1) ) なので, 乱数によらず必ず 2 になる
my sub create_command (%args) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id           => 'player',
    intellect    => 40,
    contribution => 100,
    town_index   => 0,
    ($args{player} // {})->%*,
  });
  my $town = DTOFactory->create(towns => {
    index           => 0,
    name            => '洛陽',
    wall_durability => 500,
    ($args{town} // {})->%*,
  });

  ReinforceWallDurability->new(
    player_command => DTOFactory->create(player_commands => {}),
    command        => CommandDTO->new(id => 30),
    player         => CommandExecutorPlayer->new(
      dto   => $player_dto,
      towns => [$town],
      book  => DTOFactory->create(books => { power => $args{book_power} // 0 }),
    ),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 1 }),
      time      => Time::Piece->new(1767500000),
    ),
  );
}

subtest '城壁耐久力, 貢献値, 知力の経験値が上がり, ログが残る' => sub {
  my $command = create_command();

  $command->apply_effect();

  my $player = $command->player;
  is $player->town->wall_durability, 502, '城壁耐久力が上がる';
  is $player->contribution, 130, '貢献値が30上がる';
  is $player->abilities, object {
    call force      => object { call exp => 0 };
    call intellect  => object { call exp => 1 };
    call leadership => object { call exp => 0 };
    call popular    => object { call exp => 0 };
  }, '知力の経験値だけが1上がる';
  is \@log_messages, ['洛陽の城壁耐久力を<font color=red>+2</font>強化しました。'];
};

subtest '書物の威力も上昇量に加味される' => sub {
  # 知力だけなら int( 1 + rand(0.5) ) = 1
  my $command = create_command(player => { intellect => 20 }, book_power => 20);

  $command->apply_effect();

  is $command->player->town->wall_durability, 502;
};

subtest '上昇量は乱数で変動する' => sub {
  srand(1);

  # int( 5 + rand(2.5) )
  my %is_appeared;
  for (1 .. 200) {
    my $command = create_command(player => { intellect => 100 });
    $command->apply_effect();
    $is_appeared{ $command->player->town->wall_durability - 500 } = 1;
  }

  is [ sort { $a <=> $b } keys %is_appeared ], [ 5, 6, 7 ];
};

subtest '城壁耐久力は最大値を超えない' => sub {
  my $command = create_command(town => { wall_durability => 998 });

  $command->apply_effect();

  is $command->player->town->wall_durability, 999;
  is \@log_messages, ['洛陽の城壁耐久力を<font color=red>+1</font>強化しました。'], 'ログには実際に上がった量が残る';
};

subtest '城壁耐久力が最大でも貢献値と知力の経験値は上がる' => sub {
  my $command = create_command(town => { wall_durability => 999 });

  $command->apply_effect();

  my $player = $command->player;
  is $player->town->wall_durability, 999;
  is $player->contribution, 130;
  is $player->abilities->intellect->exp, 1;
  is \@log_messages, ['洛陽の城壁耐久力を<font color=red>+0</font>強化しました。'];
};

done_testing;
