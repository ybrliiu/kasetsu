package Kasetsu::UseCase::Game::Updater::EventExecuter::Event;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use Kasetsu::Infrastructure::Core::Logger qw( log_game log_game_summary );

has message => (
  is => 'ro',
  isa => Str,
  required => 1,
);

has proccess => (
  is => 'ro',
  isa => CodeRef,
  required => 1,
);

sub execute {
  my ($self, $town, $time) = @_;
  $self->proccess->($town);
  log_game($self->message, $time);
  log_game_summary($self->message, $time);
}

__PACKAGE__->meta->make_immutable();

1;
