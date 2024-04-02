package Kasetsu::Infrastructure::TextDatabase::Record;
use Kasetsu::Base;
use Mouse;
use Exporter qw( import );

use Type::Tiny;
use Type::Utils::Generics qw( class_generics T );
use aliased 'Kasetsu::Infrastructure::TextDatabase::Columns';

our @EXPORT_OK = qw( RecordType );

# dto_class の型を外部から拡張したいときのために使用する総称型
# Type::Library を使わないのは meta が conflict するため
class_generics RecordType => (
  class_name => __PACKAGE__,
  attributes => +{ dto_class => T(0) },
);

has dto_class => (
  is       => 'ro',
  isa      => ClassName,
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
