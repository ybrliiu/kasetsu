package Kasetsu::Infrastructure::PerlFileDatabase::NestedColumn;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;
BEGIN { extends 'Kasetsu::Infrastructure::PerlFileDatabase::Column' }

use Type::Tiny;
use Kasetsu::Infrastructure::PerlFileDatabase::Record qw( RecordType );

has record => (
  is       => 'ro',
  isa      => RecordType,
  required => 1,
);

has '+type_constraint' => (
  init_arg => undef,
  isa      => InstanceOf['Type::Tiny'],
  lazy     => 1,
  default  => sub {
    my $self = shift;
    InstanceOf[ $self->record->dto_class ];
  },
);

1;
