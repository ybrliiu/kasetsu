package Kasetsu::Type::Utils::Generics;
use Kasetsu::Base;
use Exporter qw( import );

our @EXPORT_OK = qw( generics T );
our %EXPORT_TAGS = ( all => \@EXPORT_OK );

use Kasetsu::Type::Utils::Generics::TypeParameterType qw( T );
use aliased 'Kasetsu::Type::Utils::Generics::Factory';
use Sub::Util qw( set_prototype );

sub generics {
  state $c = do {
    my $NamedOptionsType = Dict[
      class_name => ClassName,
      attributes => HashRef[ InstanceOf['Type::Tiny'] ],
    ];
    compile(Str, slurpy $NamedOptionsType);
  };
  my ($name, $args) = $c->(@_);
  my ($class_name, $type_template_of_attribute) = $args->@{qw( class_name attributes )};

  my $code = sub {
    state $c = compile(ArrayRef);
    my ($type_parameters) = $c->(@_);

    my $factory = Factory->new(
      name                       => $name,
      class_name                 => $class_name,
      type_template_of_attribute => $type_template_of_attribute,
      type_parameters            => $type_parameters,
    );
    $factory->create();
  };
  set_prototype(';$', $code);
  $code;
}

1;
