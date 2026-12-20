# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Battle';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date towns countries town_defenders )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $protection_months = IndexIni->PROTECTION_MONTHS_AFTER_FOUNDING;

# プレイヤーは魏の許昌にいる
#
#   y\x  0     1     2     5
#   1    陳留  許昌  濮陽
#   2          江陵
#   5                      建業
my sub store_towns () {
  $db->get_collection('towns')->store_all_rows([
    DTOFactory->create(towns => { index => 0, name => '許昌', country_id => 1, x => 1, y => 1 }),
    DTOFactory->create(towns => { index => 1, name => '濮陽', country_id => 2, x => 2, y => 1 }),
    DTOFactory->create(towns => { index => 2, name => '建業', country_id => 2, x => 5, y => 5 }),
    DTOFactory->create(towns => { index => 3, name => '江陵', country_id => 0, x => 1, y => 2 }),
    DTOFactory->create(towns => { index => 4, name => '陳留', country_id => 1, x => 0, y => 1 }),
  ]);
}

my sub store_countries (%months_since_founding_of_country_id) {
  my %months = ( 1 => $protection_months, 2 => $protection_months, %months_since_founding_of_country_id );
  $db->get_collection('countries')->store_all_rows([
    DTOFactory->create(countries => { index => 0, id => 1, name => '魏', months_since_founding => $months{1} }),
    DTOFactory->create(countries => { index => 1, id => 2, name => '呉', months_since_founding => $months{2} }),
  ]);
}

my sub create_command (%args) {
  store_towns();
  store_countries( ($args{months_since_founding} // {})->%* );

  my $player_dto = DTOFactory->create(players => {
    id            => 'attacker',
    name          => '曹操',
    country_id    => 1,
    town_index    => 0,
    soldier_count => 10,
    ($args{player} // {})->%*,
  });

  Battle->new(
    # 攻め込む都市は extra_3 に保存されている
    player_command => DTOFactory->create(player_commands => { extra_3 => $args{town_index} // 1 }),
    command        => CommandDTO->new(id => 30, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => $db->get_collection('towns')->fetch_all_rows()),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '条件を満たせば攻め込める' => sub {
  is create_command()->try_execute(), undef;
};

subtest '自国の都市には攻め込めない' => sub {
  is create_command(town_index => 4)->try_execute(), '自国には攻められません。';
};

subtest '隣接していない都市には攻め込めない' => sub {
  is create_command(town_index => 2)->try_execute(), '建業には隣接していません。';
};

subtest '兵0では攻め込めない' => sub {
  is create_command(player => { soldier_count => 0 })->try_execute(), '兵0では攻められません。';
};

subtest '攻め込む先の国が建国直後' => sub {
  my $months = $protection_months - 1;
  is create_command(months_since_founding => { 2 => $months })->try_execute(),
    "呉国にはまだ攻められません。（${months}ターン）";
};

subtest '自国が建国直後' => sub {
  my $months = $protection_months - 1;
  is create_command(months_since_founding => { 1 => $months })->try_execute(),
    "魏国はまだ攻められません。（${months}ターン）";
};

subtest '無所属の都市には建国直後の判定をしない' => sub {
  is create_command(town_index => 3)->try_execute(), undef;
};

done_testing;
