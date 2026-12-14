package Kasetsu::UseCase::Game::Updater::EventExecuter;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use Kasetsu::Infrastructure::Core::Logger qw( log_game log_game_summary );

use aliased 'Kasetsu::UseCase::Core::GameYM';

use List::Util qw( min );

use constant OCCURRENCE_RATE => 1 / 40;

my @EVENT_PROCESSES = (
  wrap_sub(InstanceOf[TownDTO], Any, sub ($town) {
    $town->farm( int($town->farm * 0.8) );
  }),
  wrap_sub(InstanceOf[TownDTO], Any, sub ($town) {
    $town->farm( int($town->farm * 0.9) );
    $town->business( int($town->business * 0.9) );
    $town->wall( int($town->wall * 0.9) );
  }),
  wrap_sub(InstanceOf[TownDTO], Any, sub ($town) {
    $town->farmer( int($town->farmer * 0.8) );
  }),
  wrap_sub(InstanceOf[TownDTO], Any, sub ($town) {
    $town->farm( min( int($town->farm * 1.2), $town->farm_max ) );
  }),
  wrap_sub(InstanceOf[TownDTO], Any, sub ($town) {
    $town->farm( int($town->farm * 0.8) );
    $town->business( int($town->business * 0.8) );
    $town->wall( int($town->wall * 0.8) );
    $town->farmer( int($town->farmer * 0.9) );
  }),
  wrap_sub(InstanceOf[TownDTO], Any, sub ($town) {
    $town->business( min( int($town->business * 1.1), $town->business_max ) );
    $town->farmer( min( int($town->farmer * 1.1), $town->farmer_max ) );
  }),
);

my @EVENT_LOG_MESSAGES = (
  'いなごの大群が畑を襲いました！',
  '洪水がおこりました！各地で被害が出ています！',
  '疫病が流行っているようです。街の人々も苦しんでいます。。',
  '今年は豊作になりそうです。',
  '大地震がおこりました！',
  '各町の商店が賑わっています。',
);

install_method execute => [ InstanceOf[GameDateDTO], InstanceOf['Time::Piece'] ], Any, sub ($class, $game_date, $time) {

  if ( $class->_is_hit_event() ) {
    my $towns_file = TextDatabase->database->get_collection('towns');
    my $towns = $towns_file->fetch_all_rows();
    my $occur_event_index = $class->_choose_event_index(scalar @EVENT_PROCESSES);
    for my $town (@$towns) {
      $EVENT_PROCESSES[$occur_event_index]->($town);
    }
    $towns_file->store_all_rows($towns);

    my $game_ym = GameYM->new(
      year_of_game_start => IndexIni->YEAR_OF_GAME_START,
      game_date_dto => $game_date,
    );
    my $log_message = "<font color=red>【イベント】</font>[@{[ $game_ym->format() ]}]$EVENT_LOG_MESSAGES[$occur_event_index]";
    log_game($log_message, $time);
    log_game_summary($log_message, $time);
  }
};

# テスト時にmockできるように切り出し
install_method _is_hit_event => [], Bool, sub ($class) {
  rand(1) < OCCURRENCE_RATE;
};

# テスト時にmockできるように切り出し
install_method _choose_event_index => Int, Int, sub ($class, $event_num) {
  int rand $event_num;
};

1;
