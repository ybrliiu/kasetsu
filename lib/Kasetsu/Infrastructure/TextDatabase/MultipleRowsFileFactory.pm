package Kasetsu::Infrastructure::TextDatabase::MultipleRowsFileFactory;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::Infrastructure::TextDatabase::FileFactoryRole';

use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use Kasetsu::Infrastructure::TextDatabase::Record qw( RecordType );

sub create {
  my $self = shift;
  state $c = compile_named(
    record => RecordType,
    path   => Str,
  );
  my ($record, $path) = $c->(@_)->@{qw( record path )};
  MultipleRowsFile->new(
    path   => $path,
    record => $record,
  );
}

__PACKAGE__->meta->make_immutable;

1;
