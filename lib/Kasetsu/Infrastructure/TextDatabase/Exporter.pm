package Kasetsu::Infrastructure::TextDatabase::Exporter;
use Kasetsu::Base;
use Exporter qw( import );

use Type::Tiny;
use aliased 'Kasetsu::Infrastructure::TextDatabase::Column';
use aliased 'Kasetsu::Infrastructure::TextDatabase::NestedColumn';
use aliased 'Kasetsu::Infrastructure::TextDatabase::JSONColumn';

my @COLUMN_CLASSES_ALIAS = qw(
  Column
  NestedColumn
  JSONColumn
);

our @EXPORT_OK = (
  'DEFAULT_SEPARATOR',
  @COLUMN_CLASSES_ALIAS,
);

our %EXPORT_TAGS = (
  column_classes_alias => \@COLUMN_CLASSES_ALIAS,
);

use constant DEFAULT_SEPARATOR => '<>';


1;
