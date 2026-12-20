# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::SalaryReceiver';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::RankUpService';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor';
use Time::Piece;
use File::Temp;
use File::Spec;

# 給料の計算, 昇格処理, 国ごとの貢献値の合計, コマンド実行対象の判定はそれぞれの単体テストで確認しているため,
# ここでは process がそれらをどう呼び出し, 結果をどう扱うかを確認する

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players towns game_date player_logs player_commands game_log )]);
my $players_dir = $db->get_collection('players');
my $game_date_file = $db->get_collection('game_date');
my $player_logs_dir = $db->get_collection('player_logs');
my $player_commands_dir = $db->get_collection('player_commands');
my $game_log_file = $db->get_collection('game_log');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# 本番のロックディレクトリを使わないよう, 一時ディレクトリの中でロックする
my $lock_temp_dir = File::Temp->newdir();
my $lock_dir = File::Spec->catdir("$lock_temp_dir", 'lockdir');
my $_locker_mock = mock ProcessExclusiveLocker, => ( override => [ dirname => sub { $lock_dir } ] );

my $command_executor_mock = mock CommandExecutor, => (
  override => [ execute => sub {} ],
);

# 給料の受取と昇格処理は呼び出しを記録するだけにする
my $salary_receiver_mock = mock SalaryReceiver, => (
  track => 1,
  override => [
    receive_salary_in_money => sub ($class, %args) {
      $args{player}->money(9999);
      123;
    },
    receive_salary_in_rice => sub ($class, %args) {
      $args{player}->rice(9999);
      456;
    },
  ],
);
my $rank_up_service_mock = mock RankUpService, => (
  track => 1,
  override => [
    try_rank_up => sub ($class, $player, $player_logger) {
      $player_logger->log('昇格');
    },
  ],
);

my $update_time = IndexIni->UPDATE_TIME_PER_TURN;
my $month_end_at = 1767500000;
my $executable_at = $month_end_at - 2 * $update_time;
my $time = Time::Piece->new($month_end_at);

my %initial_params_of_id = (
  a => { country_id => 1, contribution => 100, command_execute_at => $executable_at },
  b => { country_id => 1, contribution => 300, command_execute_at => $executable_at },
  # 国2は貢献値合計が0
  c => { country_id => 2, contribution => 0, command_execute_at => $executable_at },
  # 月の更新時刻を過ぎているためコマンド実行対象外. 貢献値は国の合計には含まれる
  z => { country_id => 1, contribution => 400, command_execute_at => $month_end_at },
);

my sub setup ($month) {
  $_->clear_sub_tracking() for $salary_receiver_mock, $rank_up_service_mock;
  $game_date_file->store_row(DTOFactory->create(game_date => +{ month => $month, month_end_at => $month_end_at }));
  for my ($id, $params) (%initial_params_of_id) {
    $players_dir->file_of_id($id)->store_row(DTOFactory->create(players => +{
      id => $id, money => 1000, rice => 1000, %$params,
    }));
    # ログファイルが存在しないと追記できないため空のファイルを用意する
    $player_logs_dir->file_of_id($id)->touch();
    $player_commands_dir->file_of_id($id)->touch();
  }
}

my sub teardown () {
  $_->delete() for $players_dir->all_exists_files()->@*;
  $_->delete() for $player_logs_dir->all_exists_files()->@*;
  $_->delete() for $player_commands_dir->all_exists_files()->@*;
  $game_log_file->delete_all_rows();
  $game_date_file->delete();
}

my sub fetch_player ($id) {
  $players_dir->file_of_id($id)->fetch_row();
}

# 新しいログが先頭
my sub fetch_player_log_lines ($id) {
  [ map { $_->line } $player_logs_dir->file_of_id($id)->fetch_all_rows()->@* ];
}

# 給料受取の呼び出しごとの [プレイヤーID, 国の貢献値合計]
my sub salary_calls ($method_name) {
  [
    sort { $a->[0] cmp $b->[0] }
    map {
      my @args = $_->{args}->@*;
      shift @args; # $class を捨てる
      my %args = @args;
      [ $args{player}->id, $args{total_player_contribution_of_country} ]
    }
    ( $salary_receiver_mock->sub_tracking->{$method_name} // [] )->@*
  ];
}

# 昇格処理が呼び出されたプレイヤーのID
my sub rank_up_player_ids () {
  [
    sort
    map { $_->{args}[1]->id }
    ( $rank_up_service_mock->sub_tracking->{try_rank_up} // [] )->@*
  ];
}

subtest '1月' => sub {
  setup(1);

  PlayersTurnProcessor->process($time);

  is salary_calls('receive_salary_in_money'), [ [ a => 800 ], [ b => 800 ], [ c => 1 ] ], 'コマンド実行対象のプレイヤーが, 所属国の貢献値合計(0の場合は1)で金の給料を受け取る';
  is salary_calls('receive_salary_in_rice'), [], '米の給料は受け取らない';
  is rank_up_player_ids(), [qw( a b c )], '昇格処理が呼ばれる';

  is fetch_player('a')->money, 9999, '給料受取による変更が保存される';
  is fetch_player_log_lines('a'), [
    match qr/^1月:税金で<font color=red>123<\/font>の金を徴収しました。/,
    match qr/^昇格/,
  ], '昇格処理の後に給料のログが残る';
  is fetch_player_log_lines('z'), [], '対象外のプレイヤーにはログが残らない';

  teardown();
};

subtest '7月' => sub {
  setup(7);

  PlayersTurnProcessor->process($time);

  is salary_calls('receive_salary_in_rice'), [ [ a => 800 ], [ b => 800 ], [ c => 1 ] ], 'コマンド実行対象のプレイヤーが, 所属国の貢献値合計(0の場合は1)で米の給料を受け取る';
  is salary_calls('receive_salary_in_money'), [], '金の給料は受け取らない';
  is rank_up_player_ids(), [qw( a b c )], '昇格処理が呼ばれる';

  is fetch_player('a')->rice, 9999, '給料受取による変更が保存される';
  is fetch_player_log_lines('a'), [
    match qr/^7月:収穫で<font color=red>456<\/font>の食料を収穫しました。/,
    match qr/^昇格/,
  ], '昇格処理の後に給料のログが残る';

  teardown();
};

subtest '1, 7月以外' => sub {
  setup(3);

  PlayersTurnProcessor->process($time);

  is $salary_receiver_mock->sub_tracking, {}, '給料の受取は行われない';
  is $rank_up_service_mock->sub_tracking, {}, '昇格処理は行われない';
  is fetch_player_log_lines($_), [], "$_: ログは残らない" for sort keys %initial_params_of_id;

  teardown();
};

subtest 'コマンド実行対象のプレイヤーのみ command_execute_at が1ターン分進む' => sub {
  setup(3);

  PlayersTurnProcessor->process($time);

  is fetch_player($_)->command_execute_at, $executable_at + $update_time, $_ for qw( a b c );
  is fetch_player('z')->command_execute_at, $month_end_at, '対象外のプレイヤーは変わらない';

  teardown();
};

subtest '放置プレイヤーの削除' => sub {
  my $max_idle_turn = IndexIni->MAX_IDLE_TURN;

  my sub set_idle_turns ($id, $idle_turns) {
    my $player = fetch_player($id);
    $player->name("name_$id");
    $player->idle_turns($idle_turns);
    $players_dir->file_of_id($id)->store_row($player);
  }

  setup(3);
  set_idle_turns(a => $max_idle_turn + 1);
  set_idle_turns(b => $max_idle_turn);
  # コマンド実行対象外
  set_idle_turns(z => $max_idle_turn + 1);

  ok lives { PlayersTurnProcessor->process($time) }, '例外が発生しない' or note $@;

  ok !$players_dir->file_of_id('a')->is_exists, '放置ターン数が最大値を超えたプレイヤーは削除される';
  ok $players_dir->file_of_id('b')->is_exists, '最大値ちょうどのプレイヤーは削除されない';
  ok $players_dir->file_of_id('z')->is_exists, 'コマンド実行対象外のプレイヤーは最大値を超えていても削除されない';
  is [ map { $_->line } $game_log_file->fetch_all_rows()->@* ], [
    match qr/^\[放置\]：name_aは削除されました。/,
  ], '削除されたプレイヤーのログのみ残る';

  teardown();
};

subtest 'ロック' => sub {
  subtest '更新後はロックが解除される' => sub {
    setup(1);

    PlayersTurnProcessor->process($time);

    ok !-e $lock_dir;

    teardown();
  };

  subtest '更新中に例外が発生してもロックが解除される' => sub {
    setup(1);
    my $_mock = mock SalaryReceiver, => ( override => [ receive_salary_in_money => sub { die "error\n" } ] );

    like dies { PlayersTurnProcessor->process($time) }, qr/^error/, '例外はそのまま投げられる';
    ok !-e $lock_dir;

    teardown();
  };

  subtest 'ロック中は更新できない' => sub {
    setup(1);
    mkdir $lock_dir or die $!;

    like dies { PlayersTurnProcessor->process($time) }, qr/排他ロックを取得できませんでした/;
    is $salary_receiver_mock->sub_tracking, {}, '更新処理は行われない';

    rmdir $lock_dir;
    teardown();
  };
};

done_testing;
