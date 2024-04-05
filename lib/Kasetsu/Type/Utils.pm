package Kasetsu::Type::Utils;
use Kasetsu::Base;
use Exporter qw( import );
use Type::Tiny;
use Module::Runtime qw( is_module_name );

our @EXPORT_OK = qw(
  TypeConstraintType
  MaybeClassName
);

use constant TypeConstraintType => HasMethods[qw( check get_message )];

# Types::Standard の ClassName はロード済みのクラスである必要があるので,
# MetaDTOClassCreator で作ったクラスをチェックしたいときに使えないから作った型
use constant MaybeClassName => Type::Tiny->new(
  name       => 'MaybeClassName',
  constraint => sub {
    my $val = shift;
    is_module_name($val);
  },
);

1;
