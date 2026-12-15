# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::SalaryReceiver';

my ($db, $_temp_files) = DatabaseBuilder->build([qw( towns )]);
my $towns_file = $db->get_collection('towns');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

$towns_file->store_all_rows([
  DTOFactory->create(towns => +{ index => 0, country_id => 1, business => 1000, farmer => 10000, farm => 9999 }),
  DTOFactory->create(towns => +{ index => 1, country_id => 1, business => 500,  farmer => 2500,  farm => 9999 }),
  # 3 * 8 * 1000 / 10000 = 2.4 => 2
  DTOFactory->create(towns => +{ index => 2, country_id => 1, business => 3,    farmer => 1000,  farm => 9999 }),
  DTOFactory->create(towns => +{ index => 3, country_id => 2, business => 9999, farmer => 10000, farm => 9999 }),
]);

subtest '自国の都市の商業値から収入を計算する' => sub {
  my $player = PlayerDTO->new(country_id => 1);
  # 8000 + 1000 + 2
  is SalaryReceiver->_calc_country_money_income($player), 9002, '都市ごとに切り捨てて合計する';
};

subtest '都市を持たない国の収入は0' => sub {
  my $player = PlayerDTO->new(country_id => 3);
  is SalaryReceiver->_calc_country_money_income($player), 0;
};

done_testing;
