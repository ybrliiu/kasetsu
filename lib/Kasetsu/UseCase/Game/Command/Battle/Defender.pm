package Kasetsu::UseCase::Game::Command::Battle::Defender;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with qw(
  Kasetsu::UseCase::Game::Command::Battle::PlayerRole
  Kasetsu::UseCase::Core::Player::WithWeaponRole
);

use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

has is_wall => (
  is      => 'ro',
  isa     => Bool,
  default => 0,
);

BEGIN {
  has dto => (
    is       => 'ro',
    isa      => InstanceOf[PlayerDTO],
    handles  => [ map { $_->name } PlayerDTO->meta->get_all_attributes ],
    required => 1,
  );

  install_method calc_attack_power => [], PositiveOrZeroInt, sub ($self) {
    $self->force
      + $self->weapon->power
      + $self->soldier_attack_power();
  };
};

__PACKAGE__->meta->make_immutable;

1;
