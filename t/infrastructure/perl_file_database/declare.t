use Kasetsu::Base;
use Test2::V0;

package SomeDatabase {
  use Kasetsu::Base;
  use Kasetsu::Infrastructure::PerlFileDatabase::Declare;

  file {
    name 'weapons';
    path 't/infrastructure/perl_file_database/perl_file/weapons.pl';
    record {
      dto_class 'Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon';
      attribute 'index' => Int;
      column 'name' => Str;
      nested_column 'attributes' => record {
        dto_class 'Test::Kasetsu::Infrastructure::PerlFileDatabase::DTO::Weapon::Attributes';
        column 'force' => Int;
        column 'intellect' => Int;
        column 'leadership' => Int;
        column 'popular' => Int;
      };
    };
  };
}

use aliased 'Kasetsu::Infrastructure::PerlFileDatabase::Database';

my $db = SomeDatabase->database;
is $db, object { prop blessed => Database };
my $file = $db->get_file('weapons');
my $weapon = $file->get_row(0);
is $weapon, object {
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

done_testing;
