# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::BuyWeapon';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date weapons )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

# 今の武器の売値は int( 101 * 0.6 ) = 60
$db->get_collection('weapons')->store_all_rows([
  DTOFactory->create(weapons => { index => 0, name => '青銅の剣', price => 101 }),
  DTOFactory->create(weapons => { index => 1, name => '鉄の剣',   price => 202 }),
]);

my sub create_command (%args) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id           => 'player',
    weapon_index => 0,
    money        => 1000,
    ($args{player} // {})->%*,
  });

  BuyWeapon->new(
    player_command => DTOFactory->create(player_commands => {
      extra_3 => 1, # 購入する武器の番号
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 22, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '今の武器を売って購入する' => sub {
  my $command = create_command(player => { contribution => 100 });

  $command->apply_effect();

  my $player = $command->player;
  is $player->weapon_index, 1, '購入した武器に替わる';
  is $player->money, 858, '1000 - 202 + 60';
  is $player->contribution, 100, '貢献値は上がらない';
  is \@log_messages, ['武器:青銅の剣を金<font color=red>60</font>で売り鉄の剣を購入しました。'];
};

done_testing;
