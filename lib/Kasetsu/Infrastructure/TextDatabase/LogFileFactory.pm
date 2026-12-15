package Kasetsu::Infrastructure::TextDatabase::LogFileFactory;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::Infrastructure::TextDatabase::FileFactoryRole';

use aliased 'Kasetsu::Infrastructure::TextDatabase::LogFile';
use Kasetsu::Infrastructure::TextDatabase::Record qw( RecordType );

has max_lines => (
  is       => 'ro',
  isa      => Int,
  required => 1,
);

sub create {
  my $self = shift;
  state $c = compile_named(
    record => RecordType,
    path   => Str,
  );
  my ($record, $path) = $c->(@_)->@{qw( record path )};
  LogFile->new(
    max_lines => $self->max_lines,
    path      => $path,
    record    => $record,
  );
}

__PACKAGE__->meta->make_immutable;

1;
