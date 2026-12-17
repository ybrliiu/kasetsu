# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::JoinCountry';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date countries game_log )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

$db->get_collection('countries')->store_all_rows([
  DTOFactory->create(countries => { index => 0, id => 1, name => '魏' }),
  DTOFactory->create(countries => { index => 1, id => 2, name => '呉' }),
]);

my sub create_command (%args) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id         => 'player',
    name       => '曹操',
    country_id => 0,
    ($args{player} // {})->%*,
  });

  JoinCountry->new(
    player_command => DTOFactory->create(player_commands => {
      extra_3 => 2, # 仕官する国のID
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 21, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '仕官した国に所属し, プレイヤーとゲーム全体のログが残る' => sub {
  $db->get_collection('game_log')->delete_all_rows();
  my $command = create_command();

  $command->apply_effect();

  is $command->player->country_id, 2;
  is \@log_messages, ['曹操は呉へ仕官しました。'];
  is $db->get_collection('game_log')->fetch_all_rows(), [
    object { call line => '3月:曹操は呉へ仕官しました。(12日10時20分30秒)' },
  ];
};

done_testing;
