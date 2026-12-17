package Kasetsu::UseCase::Core::Player::WithTownRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

use List::Util qw( first );

requires 'town_index';

has towns => (
  is       => 'ro',
  isa      => ArrayRef[InstanceOf[TownDTO]],
  required => 1,
);

has town => (
  is      => 'ro',
  isa     => Maybe[InstanceOf[TownDTO]],
  lazy    => 1,
  builder => sub ($self) {
    first { $_->index == $self->player->town_index } $self->towns->@*;
  },
);


1;
