package Kasetsu::UseCase::Game::Updater;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use constant PlayerUpdateLogDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::PlayerUpdateLog';

use aliased 'Kasetsu::UseCase::Core::GameYM';
use aliased 'Kasetsu::UseCase::Game::Updater::EventExecutor';

use List::Util qw( max min );
use Kasetsu::UseCase::Core::Logger qw( log_game );

install_method update => InstanceOf['Time::Piece'], Any, sub ($class, $time) {
  my $db = TextDatabase->database;
  my $game_date_file = $db->get_collection('game_date');
  my $game_date = $game_date_file->fetch_row();

  return unless $game_date->month_end_at + IndexIni->UPDATE_TIME_PER_TURN < $time->epoch;

  if ( $game_date->month_end_at == 0 ) {
    $game_date->month_end_at( $time->epoch );
    log_game('ゲームプログラムを開始しました。', $time);
  }
  else {
    $game_date->month_end_at( $game_date->month_end_at + IndexIni->UPDATE_TIME_PER_TURN );
  }

  $game_date->month( $game_date->month + 1 );
  if ( $game_date->month > 12 ) {
    $game_date->month(1);
    $game_date->elapsed_year( $game_date->elapsed_year + 1 );
  }
  $game_date_file->store_row($game_date);

  if ( IndexIni->IS_PLAYER_UPDATE_LOG_AVAILABLE ) {
    my $game_ym = GameYM->new(
      year_of_game_start => IndexIni->YEAR_OF_GAME_START,
      game_date_dto => $game_date,
    );
    my $player_update_log =
      PlayerUpdateLogDTO->new(line => "===============[@{[ $game_ym->format() ]}]=================");
    $db->get_collection('player_update_logs')->append_row($player_update_log);
  }

  $class->_increment_months_after_establish_of_countries();

  if ($game_date->month == 1) {
    log_game($game_date->month . '月:<font color=orange>税金</font>で各武将に給与が支払われました。', $time);
  }
  elsif ($game_date->month == 7) {
    log_game($game_date->month . '月:<font color=orange>収穫</font>で各武将に米が支払われました。', $time);
  }

  if ($game_date->month == 1 || $game_date->month == 7) {
    my $towns_file = $db->get_collection('towns');
    my $towns = $towns_file->fetch_all_rows();
    $class->_fluctuate_towns_rice_price($towns);
    $class->_flow_towns_farmer($towns);
    $towns_file->store_all_rows($towns);
  }

  EventExecutor->execute($game_date, $time);

};

sub _increment_months_after_establish_of_countries($class) {
  my $countries_file = TextDatabase->database->get_collection('countries');
  my $countries = $countries_file->fetch_all_rows();
  for my $country (@$countries) {
    $country->months_after_establish( $country->months_after_establish + 1 );
  }
  $countries_file->store_all_rows($countries);
}

install_method _fluctuate_towns_rice_price => ArrayRef[ InstanceOf[TownDTO] ], Any, sub ($class, $towns) {
  for my $town (@$towns) {
    if ( int(rand(2)) == 0 ) {
      my $fluctuated_rice_price = $town->rice_price + int(rand(50)) / 100;
      $town->rice_price( min(1.2, $fluctuated_rice_price) );
    }
    else {
      my $fluctuated_rice_price = $town->rice_price - int(rand(50)) / 100;
      $town->rice_price( max(0.8, $fluctuated_rice_price) );
    }
  }
};

install_method _flow_towns_farmer => ArrayRef[ InstanceOf[TownDTO] ], Any, sub ($class, $towns) {
  for my $town (@$towns) {
    if ($town->loyalty >= 50) {
      my $inflow_farmer = max( int(80 * ($town->loyalty - 50)), 500 );
      my $farmer = min( $town->farmer + $inflow_farmer, IndexIni->MAX_FARMER );
      $town->farmer($farmer);
    }
    else {
      my $outflow_farmer = int(80 * (50 - $town->loyalty));
      my $farmer = max( $town->farmer - $outflow_farmer, 0 );
      $town->farmer($farmer);
    }
  }
};

1;

__END__


