package Kasetsu::Infrastructure::PerlFileDatabase::MetaDTOClassCreator;
use Kasetsu::Base;
use Exporter qw( import );

use Mouse::Meta::Class;
use Mouse::Meta::Attribute;
use Kasetsu::Type::Utils qw( TypeConstraintType MaybeClassName );

our @EXPORT_OK = qw( create_meta_dto_class );

sub create_meta_dto_class {
  state $AttributeParams = Dict[
    name => Str,
    isa  => TypeConstraintType,
  ];
  state $c = compile(MaybeClassName, ArrayRef[$AttributeParams]);
  my ($dto_class, $attributes_params) = $c->(@_);

  my @attributes =
    map { Mouse::Meta::Attribute->new($_->{name} => ( is => 'ro', isa => $_->{isa} )) } @$attributes_params;

  Mouse::Meta::Class->create(
    $dto_class,
    superclasses => ['Mouse::Object'],
    attributes   => \@attributes,
  );
}

1;
