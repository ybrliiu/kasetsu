use Kasetsu::Base;
use Test2::V0;

use aliased 'Kasetsu::UseCase::Game::Updater';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

my @towns = (
  TownDTO->new(
      loyalty => 100,
      farmer => 10000,
  ),
  TownDTO->new(
      loyalty => 50,
      farmer => 10000,
  ),
  TownDTO->new(
      loyalty => 49,
      farmer => 10000,
  ),
  TownDTO->new(
      loyalty => 0,
      farmer => 1000,
  ),
);

Updater->_flow_towns_farmer(\@towns);

is $towns[0]->farmer, 14000, '忠誠度50以上の場合';
is $towns[1]->farmer, 10500, '忠誠度50以上の場合は最低でも500増える';
is $towns[2]->farmer, 9920, '忠誠度50未満の場合';
is $towns[3]->farmer, 0, '農民は0未満にならない';

done_testing;
