package Kasetsu::Type::Utils::Generics::AlternativeTypes;
use v5.32;
use strictures version => 2;
use utf8;
use Type::Tiny;
use Type::Library -base;
use Types::Standard qw( Object );
use Scalar::Util ();

my $meta = __PACKAGE__->meta;

$meta->add_type({
  name                 => 'InstanceOf',
  parent               => Object,
  name_generator       => sub {
    my ($name, $param) = @_;
    "$name\[$param]";
  },
  constraint_generator => sub {
    my $class_name = shift;
    return $meta->get_type('InstanceOf') unless defined $class_name;

    if (Type::Tiny::_USE_XS) {
      Type::Tiny::XS::get_coderef_for("InstanceOf[" . $class_name . "]");
    }
    elsif (Type::Tiny::_USE_MOUSE) {
      require Mouse::Util;
      my $maker = Mouse::Util->can('generate_isa_predicate_for');
      $maker->($class_name);
    }
    else {
      sub {
        my $object = shift;
        Scalar::Util::blessed($object) && $object->isa($class_name);
      };
    }
  },
});

$meta->add_type({
  name            => 'ConsumerOf',
  parent          => Object,
  name_generator  => sub {
    my ($name, $param) = @_;
    "$name\[$param]";
  },
  constraint_generator => sub {
    my $role_name = shift;
    return $meta->get_type('ConsumerOf') unless defined $role_name;

    sub {
      my $object = shift;
      Scalar::Util::blessed($object) && do {
        my $method = $object->can('DOES') || $object->can('isa');
        $object->$method($role_name);
      };
    };
  },
});

$meta->make_immutable;

1;

__END__

=encoding utf8

=head1 NAME

Kasetsu::Type::Utils::Generics::AlternativeTypes

=head1 DESCRIPTION

Types::Standard::InstanceOf, Types::Standard::ConsumerOf とほぼ同等の型チェックができる型を提供します。

Types::Standard::InstanceOf, Types::Standard::ConsumerOf と Kasetsu::Type::Utils::Generics::TypeParameterType を組み合わせて利用できないため、作られました。
これらの型は type constraint を型引数として受け取ると型引数をそのまま返してしまうという仕様があります。
例えば InstanceOf[ T(0) ], ConsumerOf[ T(0) ] という型を作ると T(0), T(0) となってしまいます。
これでは型テンプレートとして利用できないため、同等の機能を提供する型を独自実装して利用するようにしました。


=cut
