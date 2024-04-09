package Kasetsu::UseCase::Game::PlayersUpdater;
use Kasetsu::Base;
use Kasetsu::Infrastructure::Config::GlobalVars qw( load );
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';

my $INDEX_INI = load('./script/ini_file/index.ini');

# プレイヤーデータの更新とコマンドの実行を行う

sub search_command_executable_users {
  my $db = TextDatabase->database;
  my $game_date = $db->get_collection('game_date')->fetch_row();
  my $current_time = time;
  my @users =
    grep {
      $_->command_execute_at < $game_date->month_end_at &&
      $_->command_execute_at < $current_time - $INDEX_INI->{TIME_REMAKE}
    }
    map { $_->fetch_row() }
    $db->get_collection('users')->all_exists_files()->@*;
  return \@users;
}

sub execute {
}

1;
