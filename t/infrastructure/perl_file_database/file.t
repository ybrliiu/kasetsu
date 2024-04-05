use Kasetsu::Base;
use Test2::V0;

package Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon {
  use Kasetsu::Base;
  use Mouse;
  use namespace::autoclean;
   
  has index => (
    is       => 'ro',
    isa      => Str,
    required => 1,
  );
   
  has name => (
    is       => 'ro',
    isa      => Str,
    required => 1,
  );

  has attributes => (
    is      => 'ro',
    isa      => InstanceOf['Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon::Attributes'],
    required => 1,
  );
}

package Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon::Attributes {
  use Kasetsu::Base;
  use Mouse;
  use namespace::autoclean;

  has force => (
    is       => 'ro',
    isa      => Int,
    required => 1,
  );

  has intellect => (
    is       => 'ro',
    isa      => Int,
    required => 1,
  );

  has leadership => (
    is       => 'ro',
    isa      => Int,
    required => 1,
  );

  has popular => (
    is       => 'ro',
    isa      => Int,
    required => 1,
  );
}

use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::File';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Record';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Column';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::NestedColumn';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Columns';
use File::Spec;
use Kasetsu::Home qw( detect_home_dir );

subtest 'mapping' => sub {

  my $file = File->new(
    path   => File::Spec->catfile( detect_home_dir(), qw( t infrastructure perl_file_database perl_file weapons.pl ) ),
    record => Record->new(
      dto_class => 'Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon',
      columns   => Columns->new(
        contents => [
          Column->new(
            name            => 'name',
            type_constraint => Str,
          ),
          NestedColumn->new(
            name            => 'attributes',
            type_constraint => InstanceOf['Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon::Attributes'],
            record          => Record->new(
              dto_class => 'Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon::Attributes',
              columns   => Columns->new(
                contents => [
                  Column->new(
                    name            => 'force',
                    type_constraint => Int,
                  ),
                  Column->new(
                    name            => 'intellect',
                    type_constraint => Int,
                  ),
                  Column->new(
                    name            => 'leadership',
                    type_constraint => Int,
                  ),
                  Column->new(
                    name            => 'popular',
                    type_constraint => Int,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  my $weapons = $file->mapping();

  is $weapons, array {
    item object {
      prop blessed => 'Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon';
      call index => 0;
      call name  => '竹刀';
      call attributes => object {
        prop blessed => 'Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon::Attributes';
        call force      => 100;
        call intellect  => 50;
        call leadership => 55;
        call popular    => 10;
      };
    };
  };

};

done_testing;
