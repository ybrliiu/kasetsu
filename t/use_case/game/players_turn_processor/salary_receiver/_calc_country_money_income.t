# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::SalaryReceiver';

my @towns = (
  TownDTO->new(index => 0, country_id => 1, business => 1000, farmer => 10000, farm => 9999),
  TownDTO->new(index => 1, country_id => 1, business => 500,  farmer => 2500,  farm => 9999),
  # 3 * 8 * 1000 / 10000 = 2.4 => 2
  TownDTO->new(index => 2, country_id => 1, business => 3,    farmer => 1000,  farm => 9999),
  TownDTO->new(index => 3, country_id => 2, business => 9999, farmer => 10000, farm => 9999),
);

subtest '自国の都市の商業値から収入を計算する' => sub {
  my $player = PlayerDTO->new(country_id => 1);
  # 8000 + 1000 + 2
  is SalaryReceiver->_calc_country_money_income($player, \@towns), 9002, '都市ごとに切り捨てて合計する';
};

subtest '都市を持たない国の収入は0' => sub {
  my $player = PlayerDTO->new(country_id => 3);
  is SalaryReceiver->_calc_country_money_income($player, \@towns), 0;
};

done_testing;
