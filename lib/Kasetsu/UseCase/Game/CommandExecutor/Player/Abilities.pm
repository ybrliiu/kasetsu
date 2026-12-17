package Kasetsu::UseCase::Game::CommandExecutor::Player::Abilities;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player::Ability';

has force => (
  is       => 'ro',
  isa      => InstanceOf[Ability],
  required => 1,
);

has intellect => (
  is       => 'ro',
  isa      => InstanceOf[Ability],
  required => 1,
);

has leadership => (
  is       => 'ro',
  isa      => InstanceOf[Ability],
  required => 1,
);

has popular => (
  is       => 'ro',
  isa      => InstanceOf[Ability],
  required => 1,
);

__PACKAGE__->meta->make_immutable();

1;
