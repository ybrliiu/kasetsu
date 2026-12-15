package Kasetsu::Infrastructure::TextDatabase::SingleRowFileFactory;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::Infrastructure::TextDatabase::FileFactoryRole';

use aliased 'Kasetsu::Infrastructure::TextDatabase::SingleRowFile';
use Kasetsu::Infrastructure::TextDatabase::Record qw( RecordType );

sub create {
  my $self = shift;
  state $c = compile_named(
    path   => Str,
    record => RecordType,
  );
  my ($record, $path) = $c->(@_)->@{qw( record path )};
  SingleRowFile->new(
    path   => $path,
    record => $record,
  );
}

__PACKAGE__->meta->make_immutable;

1;
