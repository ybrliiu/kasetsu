# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players )]);
my $players_dir = $db->get_collection('players');

my $update_time = IndexIni->UPDATE_TIME_PER_TURN;
my $month_end_at = 1767500000;
my $now = $month_end_at + 10 * $update_time;
my $game_date = DTOFactory->create(game_date => +{ month => 3, month_end_at => $month_end_at });

my sub create_player_and_file ($id, $command_execute_at) {
  [
    DTOFactory->create(players => +{ id => $id, command_execute_at => $command_execute_at }),
    $players_dir->file_of_id($id),
  ];
}

subtest '月の更新時刻より前かつ, 1ターン分の時間が経過しているプレイヤーが対象' => sub {
  my @players_and_files = (
    create_player_and_file(a => $month_end_at - 1),
    create_player_and_file(b => $month_end_at),
    create_player_and_file(c => $month_end_at + 1),
  );
  my $player_files = PlayersTurnProcessor->_filter_command_executable_player_files({
    players_and_files => \@players_and_files,
    time              => Time::Piece->new($now),
    game_date         => $game_date,
  });

  is [ map { $_->path } @$player_files ], array {
    item 0 => match qr/a\.cgi/;
    end;
  }, '月の更新時刻以降のプレイヤーは除外';
};

subtest '1ターン分の時間が経過していないプレイヤーは除外' => sub {
  my $time = $month_end_at - 100;
  my @players_and_files = (
    create_player_and_file(a => $time - $update_time - 1),
    create_player_and_file(b => $time - $update_time),
    create_player_and_file(c => $time - $update_time + 1),
  );
  my $player_files = PlayersTurnProcessor->_filter_command_executable_player_files({
    players_and_files => \@players_and_files,
    time              => Time::Piece->new($time),
    game_date         => $game_date,
  });

  is [ map { $_->path } @$player_files ], array {
    item 0 => match qr/a\.cgi/;
    end;
  }, 'ちょうど1ターン分の場合も除外';
};

done_testing;
