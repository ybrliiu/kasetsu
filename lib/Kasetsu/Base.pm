package Kasetsu::Base;
use 5.044000;
use strictures version => 2;
use warnings;
use utf8;

use parent 'Import::Base';

our @IMPORT_MODULES = (
  'utf8',
  '-bareword::filehandles',
  'strictures'             => [ version => 2 ],
  'warnings'               => [ NONFATAL => 'utf8' ],
  'feature'                => [qw( :5.44 )],
  'Type::Params'           => [qw( compile compile_named Invocant )],
  'Types::Standard'        => [qw( -types )],
  'Types::Common::Numeric' => [qw( PositiveInt PositiveOrZeroInt )],
  'Sub::WrapInType'        => [qw( wrap_sub wrap_method install_sub install_method )],
);

1;
