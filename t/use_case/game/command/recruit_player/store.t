# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::RecruitPlayer';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date offer_letters )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $offer_letters_file = $db->get_collection('offer_letters');

my sub create_command (%args) {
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

subtest '密書を保存する' => sub {
  $offer_letters_file->delete_all_rows();

  create_command()->store();

  is $offer_letters_file->fetch_all_rows(), [
    object {
      call receiver_id       => 'receiver';
      call sender_id         => 'player';
      call sender_town_index => 5;
      call sender_name       => '曹操';
      call message           => '魏国の使者:来い';
      call receiver_name     => '関羽';
      call send_at_formatted => '9999';
      call sender_icon       => 3;
      call sender_country_id => 1;
    },
  ];
};

subtest '新しい密書は先頭に追加する' => sub {
  $offer_letters_file->delete_all_rows();

  create_command(player_command => { extra_3 => $_ })->store() for qw( a b );

  is [ map { $_->receiver_id } $offer_letters_file->fetch_all_rows()->@* ], [qw( b a )];
};

done_testing;
