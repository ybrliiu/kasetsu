use Kasetsu::Base;
use Test2::V0;

use aliased 'Kasetsu::UseCase::Game::MonthProcessor';
# DTO クラスは TextDatabase の読み込み時に生成されるため明示的に読み込む
use Kasetsu::Infrastructure::TextDatabase;
use constant TownDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

srand(1);
my @towns = ( TownDTO->new( rice_price => 1.0 ) );

MonthProcessor->_fluctuate_towns_rice_price(\@towns);

is $towns[0]->rice_price, 1.2;

done_testing;
