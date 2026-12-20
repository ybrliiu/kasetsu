package Kasetsu::UseCase::Game::Command::Battle::DefenderLogger;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

extends 'Kasetsu::UseCase::Game::PlayerLogger';

use aliased 'Kasetsu::UseCase::Game::Command::Battle::Defender';

has '+player' => (
  is       => 'ro',
  isa      => InstanceOf[Defender],
  required => 1,
);

install_method log => Str, Any, sub ($self, $message) {
  return if $self->player->is_wall;
  $self->SUPER::log_with_month($message);
};

install_method log_with_month => Str, Any, sub ($self, $message) {
  return if $self->player->is_wall;
  $self->SUPER::log_with_month($message);
};

__PACKAGE__->meta->make_immutable;

1;
