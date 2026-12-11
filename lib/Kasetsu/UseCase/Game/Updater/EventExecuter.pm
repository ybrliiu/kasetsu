package Kasetsu::UseCase::Game::Updater::EventExecuter;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';
use Kasetsu::Infrastructure::Core::Logger qw( log_game log_game_summary );

use aliased 'Kasetsu::UseCase::Core::GameYM';

use List::Util qw( min );

my @EVENT_PROCESSES = (
  wrap_sub(InstanceOf[TownDTO], [], sub ($town) {
    $town->farm( int($town->farm * 0.8) );
    return;
  }),
  wrap_sub(InstanceOf[TownDTO], [], sub ($town) {
    $town->farm( int($town->farm * 0.9) );
    $town->business( int($town->business * 0.9) );
    $town->wall( int($town->wall * 0.9) );
    return;
  }),
  wrap_sub(InstanceOf[TownDTO], [], sub ($town) {
    $town->farmer( int($town->farmer * 0.8) );
    return;
  }),
  wrap_sub(InstanceOf[TownDTO], [], sub ($town) {
    $town->farm( min( int($town->farm * 1.2), $town->farm_max ) );
    return;
  }),
  wrap_sub(InstanceOf[TownDTO], [], sub ($town) {
    $town->farm( int($town->farm * 0.8) );
    $town->business( int($town->business * 0.8) );
    $town->wall( int($town->wall * 0.8) );
    $town->farmer( int($town->farmer * 0.9) );
    return;
  }),
  wrap_sub(InstanceOf[TownDTO], [], sub ($town) {
    $town->business( min( int($town->business * 1.1), $town->business_max ) );
    $town->farmer( min( int($town->farmer * 1.1), $town->farmer_max ) );
    return;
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

install_method execute => +{ game_ym => InstanceOf[GameYM], time => InstanceOf['Time::Piece'] }, [], sub ($class, $args) {
  my ($game_ym, $time) = @$args{qw( game_ym time )};

  if ( int(rand(40)) == 0 ) {
    my $towns_file = TextDatabase->database->get_collection('towns');
    my $towns = $towns_file->fetch_all_rows();
    my $occur_event_index = int(rand(@EVENT_PROCESSES));
    for my $town (@$towns) {
      $EVENT_PROCESSES[$occur_event_index]->($town);
    }
    $towns_file->store_all_rows($towns);

    my $log_message = "<font color=red>【イベント】</font>[@{[ $game_ym->format() ]}]$EVENT_LOG_MESSAGES[$occur_event_index]";
    log_game($log_message, $time);
    log_game_summary($log_message, $time);
  }
  ();
};

1;
