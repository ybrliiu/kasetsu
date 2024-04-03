package Kasetsu::Infrastructure::PerlFileDatabase::File;
use Kasetsu::Base;
use Mouse;

use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Record';

has path => (
  is       => 'ro',
  isa      => Str,
  required => 1,
);

has record => (
  is       => 'ro',
  isa      => InstanceOf[ Record ],
  required => 1,
);

__PACKAGE__->meta->make_immutable;

1;
