use Kasetsu::Base;
use Test2::V0 qw( subtest diag ok is object prop call dies like done_testing );
use aliased 'Kasetsu::Type::Utils::Generics::Factory';
use Kasetsu::Type::Utils::Generics::TypeParameterType qw( T );

package Queue {
  use Kasetsu::Base;
  use Mouse;
  has data => (
    is      => 'ro',
    isa     => ArrayRef,
    default => sub { [] },
  );
}

my $create_queue_type = sub {
  my $type = shift;
  Factory->new(
    name                       => 'Queue',
    class_name                 => 'Queue',
    type_template_of_attribute => +{ data => ArrayRef[ T(0) ] },
    type_parameters            => [$type],
  );
};

my $factory = $create_queue_type->(Int);
my $ArrayRefInt = $factory->inject_parameter_into_template(ArrayRef[ T(0) ]);
ok $ArrayRefInt->check([1]);

my $QueueArrayRefInt = $factory->create();
is $QueueArrayRefInt->display_name, 'Queue[Int]';

ok do {
  my $queue = Queue->new(data => [ (undef) x 3 ]);
  !$QueueArrayRefInt->check($queue);
};

ok do {
  my $queue = Queue->new(data => [ 0 .. 2 ]);
  $QueueArrayRefInt->check($queue);
};

# 場合分けしてちゃんとテスト書く

done_testing;

__END__
# memo
- rename
- T[U] の対応
- factory test

