# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';

use aliased 'Kasetsu::UseCase::Game::PlayersUpdater';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( towns players game_date )]);
my $towns_file = $db->get_collection('towns');
my $players_dir = $db->get_collection('players');
my $game_date_file = $db->get_collection('game_date');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $update_time = IndexIni->UPDATE_TIME_PER_TURN;
my $month_end_at = 1767500000;
my $executable_at = $month_end_at - 2 * $update_time;
my $time = Time::Piece->new($month_end_at);

# 国1の収入 金: 1000 * 8 * 10000 / 10000 = 8000, 米: 500 * 8 * 10000 / 10000 = 4000
$towns_file->store_all_rows([
  DTOFactory->create(towns => +{ index => 0, country_id => 1, business => 1000, farm => 500, farmer => 10000 }),
]);

my %initial_params_of_id = (
  # 階級0 (最大支給額 1000)
  a => { country_id => 1, contribution => 100, rank_points => 0, command_execute_at => $executable_at },
  # 最高階級 (最大支給額 4000)
  c => { country_id => 1, contribution => 300, rank_points => IndexIni->POINTS_TO_NEXT_RANK * 100, command_execute_at => $executable_at },
  # 国2は貢献値合計が0
  b => { country_id => 2, contribution => 0, rank_points => 0, command_execute_at => $executable_at },
  # 月の更新時刻を過ぎているためコマンド実行対象外. 貢献値は国の合計には含まれる
  z => { country_id => 1, contribution => 400, rank_points => 0, command_execute_at => $month_end_at },
);

my sub setup ($month) {
  $game_date_file->store_row(DTOFactory->create(game_date => +{ month => $month, month_end_at => $month_end_at }));
  for my ($id, $params) (%initial_params_of_id) {
    $players_dir->file_of_id($id)->store_row(DTOFactory->create(players => +{
      id => $id, money => 1000, rice => 1000, %$params,
    }));
  }
}

my sub teardown () {
  $_->remove() for $players_dir->all_exists_files()->@*;
  $game_date_file->remove();
}

my sub fetch_player ($id) {
  $players_dir->file_of_id($id)->fetch_row();
}

subtest '1月は金の給料を受け取る' => sub {
  setup(1);

  PlayersUpdater->update($time);

  # 8000 * 100 / 800 + 100 * 1.3 = 1130 => 最大支給額 1000
  is fetch_player('a'), object { call money => 1000 + 1000; call rice => 1000 }, '最大支給額で頭打ち';
  # 8000 * 300 / 800 + 300 * 1.3 = 3390
  is fetch_player('c'), object { call money => 1000 + 3390; call rice => 1000 };
  is fetch_player('b'), object { call money => 1000; call rice => 1000 }, '貢献値合計が0の国でもエラーにならない';
  is fetch_player('z'), object { call money => 1000; call rice => 1000 }, '対象外のプレイヤーは受け取らない';

  teardown();
};

subtest '7月は米の給料を受け取る' => sub {
  setup(7);

  PlayersUpdater->update($time);

  # 4000 * 100 / 800 + 100 * 1.3 = 630
  is fetch_player('a'), object { call money => 1000; call rice => 1000 + 630 };
  # 4000 * 300 / 800 + 300 * 1.3 = 1890
  is fetch_player('c'), object { call money => 1000; call rice => 1000 + 1890 };
  is fetch_player('b'), object { call money => 1000; call rice => 1000 };
  is fetch_player('z'), object { call money => 1000; call rice => 1000 }, '対象外のプレイヤーは受け取らない';

  teardown();
};

subtest '1, 7月以外は給料を受け取らない' => sub {
  setup(3);

  PlayersUpdater->update($time);

  for my $id (sort keys %initial_params_of_id) {
    is fetch_player($id), object { call money => 1000; call rice => 1000 }, $id;
  }

  teardown();
};

subtest 'コマンド実行対象のプレイヤーのみ command_execute_at が1ターン分進む' => sub {
  setup(3);

  PlayersUpdater->update($time);

  is fetch_player($_)->command_execute_at, $executable_at + $update_time, $_ for qw( a b c );
  is fetch_player('z')->command_execute_at, $month_end_at, '対象外のプレイヤーは変わらない';

  teardown();
};

done_testing;
