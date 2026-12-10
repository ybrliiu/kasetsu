package Kasetsu::UseCase::Game::Updater;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::ProcessExclusiveLocker';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use Kasetsu::Infrastructure::Core::Logger qw( log_game log_game_summary );

use aliased 'Kasetsu::UseCase::Core::GameYM';
use aliased 'Kasetsu::UseCase::Game::Updater::EventExecuter';

use Time::Piece;
use List::Util qw( max min );
use Kasetsu::Infrastructure::Config::GlobalVars qw( load );
use Sub::WrapInType qw( install_method );

my $INDEX_INI = load('./script/ini_file/index.ini');

has db => (
  is => 'ro',
  isa => InstanceOf[TextDatabase],
  default => sub { TextDatabase->database },
);

install_method update => [], [], sub ($class) {

  my $db = TextDatabase->database;
  my $game_date_file = $db->get_collection('game_date');
  my $game_date = $game_date_file->fetch_row();
  my $update_time_per_turn = $INDEX_INI->{TIME_REMAKE};

  return unless $game_date->month_end_at + $update_time_per_turn < time;

  my $time = localtime;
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
    $game_date->elapsed_year( $game_date->elapsed_year + 1 );
  }
  $game_date_file->store_row($game_date);

  my $is_player_update_log_available = $INDEX_INI->{ACT_LOG};
  if ( $is_player_update_log_available ) {
    my $game_ym = GameYM->new(
      year_of_game_start => $INDEX_INI->{F_YEAR},
      game_date_dto => $game_date,
    );
    $db->get_collection('player_update_logs')->append_row("===============[@{[ $game_ym->format() ]}]=================");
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
    $class->_fluctuate_towns_price($towns);
    $class->_flow_towns_farmer($towns);
    $towns_file->store_all_rows($towns);
  }

  # EventExecuter->execute(
  # );

  return;
};

sub _increment_months_after_establish_of_countries {
  my $class= shift;
  my $countries_file = TextDatabase->database->get_collection('countries');
  my $countries = $countries_file->fetch_all_rows();
  for my $country (@$countries) {
    $country->months_after_establish( $country->months_after_establish + 1 );
  }
  $countries_file->store_all_rows($countries);
}

sub _fluctuate_towns_price {
  state $c = compilte(Invocant, ArrayRef[InstanceOf[TownDTO]]);
  my ($class, $towns) = $c->(@_);

  for my $town (@$towns) {
    if ( int(rand(2)) == 0 ) {
      my $fluctuated_price = $town->price + int(rand(50)) / 100;
      $town->price( min(1.2, $fluctuated_price) );
    }
    else {
      my $fluctuated_price = $town->price - int(rand(50)) / 100;
      $town->price( max(0.8, $fluctuated_price) );
    }
  }
}

sub _flow_towns_farmer {
  state $c = compilte(Invocant, ArrayRef[InstanceOf[TownDTO]]);
  my ($class, $towns) = $c->(@_);

  for my $town (@$towns) {
    if ($town->loyalty >= 50) {
      my $inflow_farmer = max( int(80 * ($town->loyalty - 50)), 500 );
      my $farmer = min( $town->farmer + $inflow_farmer, $INDEX_INI->{NOU_MAX} );
      $town->farmer($farmer);
    }
    else {
      my $outflow_farmer = int(80 * (50 - $town->loyalty));
      my $farmer = max( $town->farmer - $outflow_farmer, 0 );
      $town->farmer($farmer);
    }
  }
}

1;
