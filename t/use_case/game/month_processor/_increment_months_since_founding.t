use Kasetsu::Base;
use Test2::V0;
use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::UseCase::Game::MonthProcessor';

my ($db, $_temp_files) = DatabaseBuilder->build(['countries']);
my $countries_file = $db->get_collection('countries');
$countries_file->store_row(
  DTOFactory->create(countries => +{
    index => 0,
    months_since_founding => 0,
  })
);
my $mock = mock TextDatabase ,=> ( override => [ database => sub { $db } ] );

MonthProcessor->_increment_months_since_founding_of_countries();

my $country = $countries_file->fetch_all_rows()->[0];
is $country->months_since_founding, 1, '建国からの経過月数が1増加する';

done_testing;
