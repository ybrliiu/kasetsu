package Kasetsu::UseCase::Game::Updater::EventExecuter;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';

use List::Util qw( min );
use Kasetsu::Infrastructure::Core::Logger qw( log_game log_game_summary );

has db => (
  is => 'ro',
  isa => InstanceOf[TextDatabase],
  default => sub { TextDatabase->database },
);

# TODO: processは TypedCodeRef にする
my @EVENT_PROCESSES = (
  sub {
    my $town = shift;
    $town->farm( int($town->farm * 0.8) );
  },
  sub {
    my $town = shift;
    $town->farm( int($town->farm * 0.9) );
    $town->business( int($town->business * 0.9) );
    $town->wall( int($town->wall * 0.9) );
  },
  sub {
    my $town = shift;
    $town->farmer( int($town->farmer * 0.8) );
  },
  sub {
    my $town = shift;
    $town->farm( min( int($town->farm * 1.2), $town->farm_max ) );
  },
  sub {
    my $town = shift;
    $town->farm( int($town->farm * 0.8) );
    $town->business( int($town->business * 0.8) );
    $town->wall( int($town->wall * 0.8) );
    $town->farmer( int($town->farmer * 0.9) );
  },
  sub {
    my $town = shift;
    $town->business( min( int($town->business * 1.1), $town->business_max ) );
    $town->farmer( min( int($town->farmer * 1.1), $town->farmer_max ) );
  },
);

my @EVENT_LOG_MESSAGES = (
  'いなごの大群が畑を襲いました！',
  '洪水がおこりました！各地で被害が出ています！',
  '疫病が流行っているようです。街の人々も苦しんでいます。。',
  '今年は豊作になりそうです。',
  '大地震がおこりました！',
  '各町の商店が賑わっています。',
);

sub execute {
  my ($self, $time) = @_;

  if ( int(rand(40)) == 0 ) {

    my $towns_file = $self->db->get_collection('towns');
    my $towns = $towns_file->fetch_all_rows();
    my $occur_event_index = int(rand(@EVENT_PROCESSES));
    for my $town (@$towns) {
      $EVENT_PROCESSES[$occur_event_index]->execute($town);
    }
    $towns_file->store_all_rows($towns);

    # TODO:
    log_game($EVENT_LOG_MESSAGES[$occur_event_index], $time);
    log_game_summary($EVENT_LOG_MESSAGES[$occur_event_index], $time);
  }
}

__PACKAGE__->meta->make_immutable();

1;
