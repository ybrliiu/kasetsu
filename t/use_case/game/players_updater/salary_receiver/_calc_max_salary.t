# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';

use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::SalaryReceiver';

my $points_to_next_rank = IndexIni->POINTS_TO_NEXT_RANK;
my $max_rank_num = IndexIni->RANKS->$#*;

my sub max_salary_of ($rank_points) {
  SalaryReceiver->_calc_max_salary(DTOFactory->create(players => +{ rank_points => $rank_points }));
}

is max_salary_of(0), 1000, '最低階級は1000';
is max_salary_of($points_to_next_rank - 1), 1000, '階級が上がる直前';
is max_salary_of($points_to_next_rank), 1150, '階級が1つ上がると150増える';
is max_salary_of($points_to_next_rank * 3), 1450, '階級3';
is max_salary_of($points_to_next_rank * $max_rank_num), 1000 + $max_rank_num * 150, '最高階級';
is max_salary_of($points_to_next_rank * ($max_rank_num + 10)), 1000 + $max_rank_num * 150, '最高階級を超えても上限は変わらない';

done_testing;
