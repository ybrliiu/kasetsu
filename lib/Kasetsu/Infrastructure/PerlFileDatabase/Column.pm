package Kasetsu::Infrastructure::PerlFileDatabase::Column;
use Kasetsu::Base;
use Mouse;

use Kasetsu::Type::Utils qw( TypeConstraintType );

has name => (
  is       => 'ro',
  isa      => Str,
  required => 1,
);

has type_constraint => (
  is       => 'ro',
  isa      => TypeConstraintType,
  required => 1,
);

no Mouse;
__PACKAGE__->meta->make_immutable;

1;
