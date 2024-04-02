use Kasetsu::Base;
use Test2::V0 qw( subtest diag ok is object prop call array item end dies like done_testing );
use aliased 'Kasetsu::Type::Utils::Generics::TypeParameterType', 'TypeParameterType', 'T';

subtest 'Create type parameter type' => sub {
  my $T = T(0);
  is $T, object {
    prop blessed => TypeParameterType;
    call name => 'TypeParameterType';
    call type_parameter_id => 0;
  };
  my $e = dies { $T->check('some value') };
  like $e, qr/^\QCan not use this type for type constraint. (only used to identify type parameter.)\E/;
};

subtest 'Create optional type parameter type' => sub {
  my $T = T(1, optional => 1);
  is $T, object {
    prop blessed => TypeParameterType;
    call name => 'TypeParameterType';
    call type_parameter_id => 1;
    call optional => 1;
  };
};

subtest 'Parameterize' => sub {
  my $T = T(1, [Int, Int]);
  is $T->parameters, array {
    item object { prop blessed => 'Type::Tiny' } for 0, 1;
    end();
  };

  my $U = T(1, parameters => [0 .. 3], optional => 1);
  ok $U->optional;
  is $U->parameters, array {
    item $_ for 0 .. 3;
    end();
  };
};

done_testing;
