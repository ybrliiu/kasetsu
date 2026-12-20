package Kasetsu::UseCase::Game::Command::Battle::Runner::Player;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use List::Util qw( min max );

has dto => (
  is       => 'ro',
  isa      => InstanceOf[PlayerDTO],
  handles  => ['soldier_count'],
  required => 1,
);

has max_deal_damage => (
  is       => 'ro',
  isa      => PositiveOrZeroInt,
  required => 1,
);

install_method roll_deal_damage => [], PositiveInt, sub ($self) {
  max( int( rand $self->max_deal_damage ), 1 );
};

install_method take_damage => PositiveInt, PositiveInt, sub ($self, $damage) {
  my $before_soldier_count = $self->soldier_count;
  $self->soldier_count( max($self->soldier_count - $damage, 0) );
  $before_soldier_count - $self->soldier_count;
};

__PACKAGE__->meta->make_immutable;

1;
