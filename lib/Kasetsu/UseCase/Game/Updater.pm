package Kasetsu::UseCase::Game::Updater;
use Kasetsu::Base;
use Kasetsu::Infrastructure::Config::GlobalVars qw( load );
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';

use Time::Piece;
use Kasetsu::Infrastructure::Core::Logger qw( log_game log_game_summary );

my $INDEX_INI = load('./script/ini_file/index.ini');

sub main {
  my $db = TextDatabase->database;
  my $game_date_file = $db->get_collection('game_date');
  my $game_date = $game_date_file->fetch_row();
  my $time = localtime;
  my $update_time_per_turn = $INDEX_INI->{TIME_REMAKE};

  if ( $game_date->month_end_at + $update_time_per_turn < time ) {

    # game_date の初期化について調べる
    if ( $game_date->month_end_at == 0 ) {
      $game_date->month_end_at( $time->epoch );
      log_game('ゲームプログラムを開始しました。', $time);
    }
    else {
      $game_date->month_end_at( $time->epoch + $update_time_per_turn );
    }

    $game_date->month( $game_date->month + 1 );
    if ( $game_date->month > 12 ) {
      $game_date->month(1);
      $game_date->year( $game_date->year + 1 );
    }

  }
}

sub update {
}

1;
