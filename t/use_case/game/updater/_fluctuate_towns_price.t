use Kasetsu::Base;
use Test2::V0;

use aliased 'Kasetsu::UseCase::Game::Updater';
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

srand(1);
my @towns = ( TownDTO->new( price => 1.0 ) );

Updater->_fluctuate_towns_price(\@towns);

is $towns[0]->price, 1.2;

done_testing;
