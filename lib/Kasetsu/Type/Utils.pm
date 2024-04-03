package Kasetsu::Type::Utils;
use Kasetsu::Base;
use Exporter qw( import );

our @EXPORT_OK = qw( TypeConstraintType );

use constant TypeConstraintType => HasMethods[qw( check get_message )];

1;
