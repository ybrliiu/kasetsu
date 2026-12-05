package Kasetsu::UseCase::Game::Updater::EventExecuter;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::UseCase::Game::Updater::EventExecuter::Event';

use List::Util qw( min );

my @EVENTS = (
  Event->new(
    proccess => sub {
      my $town = shift;
      $town->farm( int($town->farm * 0.8) );
    },
    message => 'いなごの大群が畑を襲いました！',
  ),
  Event->new(
    proccess => sub {
      my $town = shift;
      $town->farm( int($town->farm * 0.9) );
      $town->business( int($town->business * 0.9) );
      $town->wall( int($town->wall * 0.9) );
    },
    message => '洪水がおこりました！各地で被害が出ています！',
  ),
  Event->new(
    proccess => sub {
      my $town = shift;
      $town->farmer( int($town->farmer * 0.8) );
    },
    message => '疫病が流行っているようです。街の人々も苦しんでいます。。',
  ),
  Event->new(
    proccess => sub {
      my $town = shift;
      $town->farm( min( int($town->farm * 1.2), $town->farm_max ) );
    },
    message => '今年は豊作になりそうです。',
  ),
  Event->new(
    proccess => sub {
      my $town = shift;
      $town->farm( int($town->farm * 0.8) );
      $town->business( int($town->business * 0.8) );
      $town->wall( int($town->wall * 0.8) );
      $town->farmer( int($town->farmer * 0.9) );
    },
    message => '大地震がおこりました！',
  ),
  Event->new(
    proccess => sub {
      my $town = shift;
      $town->business( min( int($town->business * 1.1), $town->business_max ) );
      $town->farmer( min( int($town->farmer * 1.1), $town->farmer_max ) );
    },
    message => '各町の商店が賑わっています。',
  ),
);

sub execute {
  my ($self, $time) = @_;

  if ( int(rand(40)) == 0 ) {
    my $towns_file = $self->db->get_collection('towns');
    my $towns = $towns_file->fetch_all_rows();
    my $occur_event_index = int(rand(@EVENTS));
    for my $town (@$towns) {
      $EVENTS[ int(rand($occur_event_index)) ]->execute($town, $time);
      # XXX: ログはtownごとに出さないので修正必要
      # XXX: processは TypedCodeRef にする
    }
    $towns_file->store_all_rows($towns);
  }
}

1;
