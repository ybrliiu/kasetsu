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

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date countries blacklist )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

$db->get_collection('countries')->store_all_rows([
  DTOFactory->create(countries => { index => 0, id => 1, name => '魏' }),
  DTOFactory->create(countries => { index => 1, id => 2, name => '呉' }),
]);

my sub store_blacklist (@player_ids) {
  $db->get_collection('blacklist')->store_all_rows([
    map { DTOFactory->create(blacklist => { player_id => $_, country_id => 0 }) } @player_ids
  ]);
}

my sub create_command (%args) {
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

subtest '無所属なら仕官できる' => sub {
  store_blacklist();
  is create_command()->try_execute(), undef;
};

subtest '国に所属していると仕官できない' => sub {
  store_blacklist();
  is create_command(player => { country_id => 1 })->try_execute(), '無所属国でなければ仕官できません。';
};

subtest '所属している国が滅亡していれば仕官できる' => sub {
  store_blacklist();
  # 滅亡しても所属国のIDは残る. 国3は一覧にない
  is create_command(player => { country_id => 3 })->try_execute(), undef;
};

subtest '存在しない国へは仕官できない' => sub {
  store_blacklist();
  is create_command(player_command => { extra_3 => 99 })->try_execute(), 'その国へは仕官できません。';
};

subtest '解雇されたプレイヤーはどの国へも仕官できない' => sub {
  store_blacklist(qw( other player ));
  is create_command(player_command => { extra_3 => 1 })->try_execute(), '魏へ仕官は拒否されました';
  is create_command(player_command => { extra_3 => 2 })->try_execute(), '呉へ仕官は拒否されました';
};

subtest '他のプレイヤーが解雇されていても仕官できる' => sub {
  store_blacklist(qw( other ));
  is create_command()->try_execute(), undef;
};

done_testing;
