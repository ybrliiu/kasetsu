# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::DefendTown';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date towns town_defenders )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $town_defenders_file = $db->get_collection('town_defenders');

my sub create_command (%args) {
  my $player_dto = DTOFactory->create(players => {
    id            => 'player',
    name          => '曹操',
    country_id    => 1,
    town_index    => 2,
    soldier_count => 1,
    ($args{player} // {})->%*,
  });

  DefendTown->new(
    player_command => DTOFactory->create(player_commands => {
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 12, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => [ DTOFactory->create(towns => { index => 2, name => '洛陽' }) ]),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

my sub store_defenders (@player_ids) {
  $town_defenders_file->store_all_rows([
    map { DTOFactory->create(town_defenders => { player_id => $_, town_index => 0 }) } @player_ids
  ]);
}

my sub fetch_defender_ids () {
  [ map { $_->player_id } $town_defenders_file->fetch_all_rows()->@* ];
}

subtest '守備についたプレイヤーの情報を保存する' => sub {
  store_defenders();

  create_command()->store();

  is $town_defenders_file->fetch_all_rows(), [
    object {
      call player_id         => 'player';
      call player_name       => '曹操';
      call town_index        => 2;
      call player_country_id => 1;
    },
  ];
};

# 戦争では先頭の守備から順に戦う
subtest '先頭に追加する' => sub {
  store_defenders(qw( a b ));

  create_command()->store();

  is fetch_defender_ids(), [qw( player a b )];
};

subtest '既に守備についている場合は登録し直す' => sub {
  store_defenders(qw( a player b ));

  create_command()->store();

  is fetch_defender_ids(), [qw( player a b )], '重複しない';
  is $town_defenders_file->fetch_row_by_index(0)->town_index, 2, '今いる都市の守備になる';
};

done_testing;
