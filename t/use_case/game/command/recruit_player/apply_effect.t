# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::RecruitPlayer';
use Time::Piece;

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

my sub create_command (%args) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id         => 'player',
    name       => '曹操',
    icon       => '3',
    town_index => 5,
    ($args{player} // {})->%*,
  });

  RecruitPlayer->new(
    player_command => DTOFactory->create(player_commands => {
      extra_1    => '関羽',             # 登用する相手の名前
      extra_2    => '魏国の使者:来い',  # 密書の内容
      extra_3    => 'receiver',         # 登用する相手のID
      extra_4    => 1,                  # コマンド入力時の所属国
      entered_at => '9999',             # 9999 は密書を表す
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 25, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '貢献値と人望の経験値が上がり, ログが残る' => sub {
  my $command = create_command(player => { contribution => 100 });

  $command->apply_effect();

  my $player = $command->player;
  is $player->contribution, 130;
  is $player->abilities, object {
    call force      => object { call exp => 0 };
    call intellect  => object { call exp => 0 };
    call leadership => object { call exp => 0 };
    call popular    => object { call exp => 1 };
  }, '人望の経験値だけが1上がる';
  is \@log_messages, ['関羽に密書を送りました。'];
};

done_testing;
