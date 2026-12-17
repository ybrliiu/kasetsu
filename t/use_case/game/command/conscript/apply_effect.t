# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Conscript';
use Time::Piece;

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

# 0: 雑兵, 1: 弓兵
my %price_of_soldier_id =
  map { $_->id => $_->price } PerlFileDatabase->database->get_file('soldiers')->get_all_rows()->@*;

# 今の兵種は 0 (雑兵)
my sub create_command (%args) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id            => 'player',
    leadership    => 60,
    soldier_count => 10,
    money         => 10000,
    town_index    => 0,
    ($args{player} // {})->%*,
  });

  Conscript->new(
    player_command => DTOFactory->create(player_commands => {
      extra_2 => 0,  # 兵種
      extra_3 => 30, # 人数
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 10, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => [
      DTOFactory->create(towns => { index => 0, farmer => 1000, loyalty => 50, ($args{town} // {})->%* }),
    ]),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '今と同じ兵種を徴兵すると兵士が増える' => sub {
  my $command = create_command(player => { contribution => 100, soldier_training => 50 });

  $command->apply_effect();

  my $player = $command->player;
  is $player->soldier_count, 40, '今の兵士に追加される';
  is $player->abilities_exp->soldier_id, 0;
  is $player->soldier_training, 20, '徴兵した人数だけ訓練度が下がる';
  is $player->money, 10000 - $price_of_soldier_id{0} * 30;
  is $player->contribution, 110;
  is $player->abilities, object {
    call force      => object { call exp => 1 };
    call intellect  => object { call exp => 0 };
    call leadership => object { call exp => 0 };
    call popular    => object { call exp => 0 };
  }, '武力の経験値だけが1上がる';
  is $player->town, object {
    call farmer  => 850;
    call loyalty => 47;
  }, '農民は人数の5倍, 民忠は人数の1/10減る';
  is \@log_messages, ['雑兵を<font color=red>+30</font>徴兵しました。'];
};

subtest '別の兵種を徴兵すると今の兵士と入れ替わる' => sub {
  my $command = create_command(player_command => { extra_2 => 1 });

  $command->apply_effect();

  my $player = $command->player;
  is $player->soldier_count, 30;
  is $player->abilities_exp->soldier_id, 1;
  is $player->money, 10000 - $price_of_soldier_id{1} * 30;
  is \@log_messages, ['弓兵を<font color=red>+30</font>徴兵しました。'];
};

subtest '兵士数は統率力を超えない' => sub {
  for my $case (
    { name => '今と同じ兵種', soldier_id => 0, conscripted_count => 10 },
    { name => '別の兵種',     soldier_id => 1, conscripted_count => 60 },
  ) {
    my ($name, $soldier_id, $count) = $case->@{qw( name soldier_id conscripted_count )};
    subtest $name => sub {
      my $command = create_command(
        player         => { soldier_count => 50 },
        player_command => { extra_2 => $soldier_id, extra_3 => 90 },
      );

      $command->apply_effect();

      my $player = $command->player;
      is $player->soldier_count, 60;
      is $player->money, 10000 - $price_of_soldier_id{$soldier_id} * $count, '費用は実際に徴兵した人数分だけかかる';
      is $player->town, object {
        call farmer  => 1000 - $count * 5;
        call loyalty => 50 - $count / 10;
      }, '都市も実際に徴兵した人数分だけ減る';
    };
  }
};

subtest '訓練度は0より下がらない' => sub {
  my $command = create_command(player => { soldier_training => 29 });

  $command->apply_effect();

  is $command->player->soldier_training, 0;
};

done_testing;
