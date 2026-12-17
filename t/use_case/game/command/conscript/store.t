# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Conscript';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date towns )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

my $towns_file = $db->get_collection('towns');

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
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => $towns_file->fetch_all_rows()),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '滞在している都市の変更だけを保存する' => sub {
  $towns_file->store_all_rows([
    map { DTOFactory->create(towns => { index => $_, farmer => 1000, loyalty => 50 }) } 0 .. 1
  ]);
  my $command = create_command(player => { town_index => 1 });

  $command->apply_effect();
  $command->store();

  is $towns_file->fetch_all_rows(), [
    object { call farmer => 1000; call loyalty => 50 },
    object { call farmer => 850;  call loyalty => 47 },
  ];
};

done_testing;
