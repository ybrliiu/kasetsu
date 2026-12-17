package Kasetsu::UseCase::Game::CommandExecutor::Player::Ability;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use constant EXP_LIMIT => 10;

has value => (
  is      => 'rw',
  isa     => Int,
  required => 1,
);

has exp => (
  is      => 'rw',
  isa     => Int,
  required => 1,
);

install_method add_exp => Int, Any, sub ($self, $increase) {
  $self->exp( $self->exp + $increase );
};

install_method increment_exp => [], Any, sub ($self) {
  $self->add_exp(1);
};

install_method apply_growth => [], Int, sub ($self) {
  return 0 if $self->exp < EXP_LIMIT;

  my $growth_value = int($self->exp / EXP_LIMIT);
  $self->value( $self->value + $growth_value );
  my $after_exp = $self->exp % EXP_LIMIT;
  $self->exp($after_exp);
  return $growth_value;
};

__PACKAGE__->meta->make_immutable();

1;
