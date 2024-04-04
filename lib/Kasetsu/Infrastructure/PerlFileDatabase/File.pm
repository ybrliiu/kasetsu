package Kasetsu::Infrastructure::PerlFileDatabase::File;
use Kasetsu::Base;
use Mouse;

use Type::Tiny;
use Kasetsu::Infrastructure::PerlFileDatabase::Record qw( RecordType );

my $IndexedDTOClassRecordType = do {
  my $IndexedDTOClassType = Type::Tiny->new(
    name       => 'IndexedDTOClassType',
    parent     => ClassName,
    constraint => sub {
      my $got = shift;
      $got->can('index');
    },
  );
  RecordType[$IndexedDTOClassType];
};

has path => (
  is       => 'ro',
  isa      => Str,
  required => 1,
);

has record => (
  is       => 'ro',
  isa      => $IndexedDTOClassRecordType,
  required => 1,
);

__PACKAGE__->meta->make_immutable;

1;
