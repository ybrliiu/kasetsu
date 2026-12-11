use Kasetsu::Base;
use Test2::V0;

use Kasetsu::Infrastructure::TextDatabase::Database;
use Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile;
use Kasetsu::Infrastructure::TextDatabase::Record;
use Kasetsu::Infrastructure::TextDatabase::Columns;
use Kasetsu::Infrastructure::TextDatabase::Column;
use File::Temp;

use aliased 'Kasetsu::UseCase::Game::Updater';

my $file = File::Temp->new();
my $db = Kasetsu::Infrastructure::TextDatabase::Database->new();
$db->add_collection(
  'countries',
  Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile->new(
    path => $file->filename,
    record => Kasetsu::Infrastructure::TextDatabase::Record->new(
      dto_class => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country',
      columns => Kasetsu::Infrastructure::TextDatabase::Columns->new(
        contents => [
          Kasetsu::Infrastructure::TextDatabase::Column->new(
            name => 'months_after_establish',
            access_control => 'ro',
            type_constraint => Int,
          ),
        ],
      ),
    ),
  ),
);
$db->get_collection('countries')->store_row(
  Kasetsu::Infrastructure::TextDatabase::DTO::Country->new(
    index => 0,
    months_after_establish => 0,
  )
);

my $mock = mock 'Kasetsu::Infrastructure::TextDatabase' => (
  override => [
    database => sub { $db },
  ]
);

Updater->_increment_months_after_establish_of_countries();

my $country = Kasetsu::Infrastructure::TextDatabase
  ->database
  ->get_collection('countries')
  ->fetch_all_rows()->[0];
is $country->months_after_establish, 1;

done_testing;
