# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::ImproveAbility';
use Time::Piece;

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

my sub create_command (%args) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id           => 'player',
    contribution => 100,
    ($args{player} // {})->%*,
  });

  ImproveAbility->new(
    player_command => DTOFactory->create(player_commands => {
      extra_3 => 1, # 1: 武力, 2: 知力, 3: 統率力
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 27, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => []),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

for my $case (
  { id => 1, name_en => 'force',      name_ja => '武力' },
  { id => 2, name_en => 'intellect',  name_ja => '知力' },
  { id => 3, name_en => 'leadership', name_ja => '統率力' },
) {
  my ($id, $name_en, $name_ja) = $case->@{qw( id name_en name_ja )};
  subtest "${name_ja}を強化する" => sub {
    my $command = create_command(player_command => { extra_3 => $id });

    $command->apply_effect();

    my $player = $command->player;
    for my $ability_name (qw( force intellect leadership popular )) {
      is $player->abilities->$ability_name->exp, $ability_name eq $name_en ? 2 : 0, $ability_name;
    }
    is $player->contribution, 100, '貢献値は上がらない';
    is \@log_messages, ["${name_ja}を強化しました。"];
  };
}

done_testing;
