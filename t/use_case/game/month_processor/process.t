use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';

use aliased 'Kasetsu::UseCase::Game::MonthProcessor';
use aliased 'Kasetsu::UseCase::Game::MonthProcessor::EventExecutor';
use Time::Piece;

my ($db, $_temp_files) =
  DatabaseBuilder->build([qw( towns game_date player_turn_logs game_log game_summary_log )]);
my $towns_file = $db->get_collection('towns');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $month_processor_mock = mock MonthProcessor, => (
  track => 1,
  override => [
    _increment_months_since_founding_of_countries => sub {},
    _fluctuate_towns_rice_price => sub {},
    _flow_towns_farmer => sub {},
  ],
);
my $_event_executor_mock = mock EventExecutor, => ( override => [ execute => sub {} ] );

my $game_date_file = $db->get_collection('game_date');
my $unix_time = 1767500000;
my $time = Time::Piece->new($unix_time);

subtest 'ゲームの更新時刻を迎えていない場合は何もしない' => sub {
  $game_date_file->store_row(DTOFactory->create(game_date => +{
    elapsed_year => 2,
    month => 3,
    month_end_at => $unix_time,
  }));

  MonthProcessor->process($time);

  my $game_date = $game_date_file->fetch_row();
  is $game_date->month, 3, '更新処理は進まないので月もそのまま';

  $game_date_file->delete();
};

subtest 'ゲームの更新時刻を迎えている場合' => sub {
  $game_date_file->store_row(DTOFactory->create(game_date => +{
    elapsed_year => 1,
    month => 2,
    month_end_at => $unix_time,
  }));

  MonthProcessor->process($time + IndexIni->UPDATE_TIME_PER_TURN + 1);

  my $game_date = $game_date_file->fetch_row();
  is $game_date->month, 3, '月が進む';
  is $game_date->month_end_at, $unix_time + IndexIni->UPDATE_TIME_PER_TURN, '更新時刻が進む';

  $game_date_file->delete();
};

subtest 'ゲーム開始直後の場合' => sub {
  $game_date_file->store_row(DTOFactory->create(game_date => +{
    elapsed_year => 0,
    month => 0,
    month_end_at => 0,
  }));

  MonthProcessor->process($time);

  my $game_date = $game_date_file->fetch_row();
  is $game_date, object {
    call elapsed_year => 0;
    call month => 1;
    call month_end_at => $unix_time;
  };

  my $game_log_file = $db->get_collection('game_log');
  like(
    $game_log_file->fetch_all_rows()->[-1]->line,
    qr/ゲームプログラムを開始しました。\(\d{2}日\d{2}時\d{2}分\d{2}秒\)/
  );
  like(
    $game_log_file->fetch_all_rows()->[0]->line,
    qr/各武将に給与が支払われました。/,
    '1月の更新なので給与が支払われる',
  );

  is $month_processor_mock->sub_tracking->{_fluctuate_towns_rice_price}->@*, 1, '1月の更新なので町の相場変動処理が行われる';

  $game_date_file->delete();
};

subtest 'プレイヤー更新ログが有効な場合' => sub {
  $game_date_file->store_row(DTOFactory->create(game_date => +{
    elapsed_year => 1,
    month => 2,
    month_end_at => $unix_time,
  }));
  my $_index_ini_mock = mock IndexIni, => (override => [ IS_PLAYER_TURN_LOG_AVAILABLE => sub { 1 } ]);

  MonthProcessor->process($time + IndexIni->UPDATE_TIME_PER_TURN + 1);

  my $game_date = $game_date_file->fetch_row();
  is $game_date->month, 3, '月が進む';

  my $player_turn_logs_file = $db->get_collection('player_turn_logs');
  like(
    $player_turn_logs_file->fetch_all_rows()->[0]->line,
    qr/^===============\[\d+年03月\]=================$/,
    '更新ログが残る'
  );

  $game_date_file->delete();
};

done_testing;
