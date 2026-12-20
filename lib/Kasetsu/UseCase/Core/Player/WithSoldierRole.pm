package Kasetsu::UseCase::Core::Player::WithSoldierRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::PerlFileDatabase';
use constant SoldierDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Soldier';

use List::Util qw( first );

requires 'abilities_exp'; # abilities_exp->soldier_id が必要

has soldier => (
  is      => 'ro',
  isa     => InstanceOf[SoldierDTO],
  lazy    => 1,
  builder => sub ($self) {
    return first { $_->id eq $self->abilities_exp->soldier_id }
      PerlFileDatabase->database->get_file('soldiers')->get_all_rows()->@*;
  },
);

1;
