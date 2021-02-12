package Kasetsu::Base;
use 5.030000;
use strictures version => 2;
use warnings;
use utf8;

use parent 'Import::Base';

our @IMPORT_MODULES = (
  'utf8',
  '-bareword::filehandles',
  'strictures'      => [ version => 2 ],
  'feature'         => [qw( :5.32 )],
  '-indirect'       => ['fatal'],
  'Type::Params'    => [qw( compile compile_named Invocant )],
  'Types::Standard' => [qw(
    Any Item Bool Maybe Undef Defined Value Str Num Int Object
    ClassName RoleName
    Ref ScalarRef ArrayRef HashRef CodeRef RegexpRef
    Map Tuple Dict Optional HasMethods Enum CycleTuple
    slurpy
  )],
  'Kasetsu::Type::Utils::Generics::AlternativeTypes' => ['-types'],
);

1;
