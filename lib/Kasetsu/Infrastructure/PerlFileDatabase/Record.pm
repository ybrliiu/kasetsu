package Kasetsu::Infrastructure::PerlFileDatabase::Record;
use Kasetsu::Base;
use Mouse;

use Type::Tiny;
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Columns';

my $DTOClassType = Type::Tiny->new(
  name       => 'DTOClassType',
  parent     => ClassName,
  constraint => sub {
    my $got = shift;
    $got->can('index');
  },
);

has dto_class => (
  is       => 'ro',
  isa      => $DTOClassType,
  required => 1,
);

has columns => (
  is       => 'ro',
  isa      => InstanceOf[Columns],
  required => 1,
);

no Mouse;
__PACKAGE__->meta->make_immutable;

1;
