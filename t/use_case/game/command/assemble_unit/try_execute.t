# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::AssembleUnit';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date towns units )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# 部隊のIDは隊長のプレイヤーIDと同じ
my sub store_units (%member_ids_of_unit_id) {
  $db->get_collection('units')->store_all_rows([
    map {
      my $unit_id = $_;
      map { DTOFactory->create(units => { id => $unit_id, name => '虎豹騎', member_id => $_ }) }
        $member_ids_of_unit_id{$unit_id}->@*;
    } sort keys %member_ids_of_unit_id
  ]);
}

my sub create_command (%args) {
  my $player_dto = DTOFactory->create(players => {
    id         => 'leader',
    town_index => 0,
    ($args{player} // {})->%*,
  });

  AssembleUnit->new(
    player_command => DTOFactory->create(player_commands => {
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 28, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => [ DTOFactory->create(towns => { index => 0, name => '洛陽' }) ]),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '隊長なら実行できる' => sub {
  store_units(leader => [qw( leader member )]);
  is create_command()->try_execute(), undef;
};

subtest '隊長でなければ実行できない' => sub {
  store_units(other => [qw( other leader )]);
  is create_command()->try_execute(), '隊長しか実行できません。', '他の部隊の隊員';

  store_units(other => [qw( other member )]);
  is create_command()->try_execute(), '隊長しか実行できません。', '部隊に入っていない';
};

done_testing;
