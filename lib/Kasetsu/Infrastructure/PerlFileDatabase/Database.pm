package Kasetsu::Infrastructure::PerlFileDatabase::Database;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::File';

has _file_of_name => (
  is      => 'ro',
  isa     => HashRef[ InstanceOf[File] ],
  default => sub { +{} },
);

sub get_file {
  state $c = compile(Invocant, Str);
  my ($self, $name) = $c->(@_);
  $self->_file_of_name->{$name} // die "File '$name' does not exists.";
}

sub add_file {
  state $c = compile(Invocant, Str, InstanceOf[File]);
  my ($self, $name, $file) = $c->(@_);
  if ( exists $self->_file_of_name->{$name} ) {
    die "File '$name' already exists.";
  }
  $self->_file_of_name->{$name} = $file;
}

__PACKAGE__->meta->make_immutable;

1;
