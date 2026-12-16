package Kasetsu::UseCase::Game::Command::RequiresOwnTownRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

use List::Util qw( first );

requires qw( try_execute );

has towns_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('towns') },
);

has towns => (
  is      => 'ro',
  isa     => ArrayRef[InstanceOf[TownDTO]],
  lazy    => 1,
  builder => sub ($self) { $self->towns_file->fetch_all_rows() },
);

has player_town => (
  is      => 'ro',
  isa     => Maybe[InstanceOf[TownDTO]],
  lazy    => 1,
  builder => wrap_method [], Maybe[InstanceOf[TownDTO]], sub ($self) {
    first { $_->index == $self->player->town_index } $self->towns;
  },
);

around try_execute => wrap_method CodeRef, Maybe[Str], sub ($orig, $self) {
  if ( $self->player_town->country_id != $self->player->country_id ) {
    return "自国ではありません。";
  }
  my $error_msg = $self->$orig();
  return $error_msg if defined $error_msg;
};

1;
