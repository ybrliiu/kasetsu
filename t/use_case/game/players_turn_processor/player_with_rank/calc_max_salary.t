# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

# DTO クラスは TextDatabase の読み込み時に生成されるため明示的に読み込む
use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::PlayerWithRank';

my $points_to_next_rank = 100;
my $ranks = [qw( rank0 rank1 rank2 rank3 )];
my $max_rank_num = $ranks->$#*;

my sub max_salary_of ($rank_points) {
  PlayerWithRank->new(
    dto => PlayerDTO->new(rank_points => $rank_points),
    ranks => $ranks,
    points_to_next_rank => $points_to_next_rank,
  )->calc_max_salary();
}

is max_salary_of(0), 1000, '最低階級は1000';
is max_salary_of($points_to_next_rank - 1), 1000, '階級が上がる直前';
is max_salary_of($points_to_next_rank), 1150, '階級が1つ上がると150増える';
is max_salary_of($points_to_next_rank * 2), 1300, '階級2';
is max_salary_of($points_to_next_rank * $max_rank_num), 1000 + $max_rank_num * 150, '最高階級';
is max_salary_of($points_to_next_rank * ($max_rank_num + 10)), 1000 + $max_rank_num * 150, '最高階級を超えても上限は変わらない';

done_testing;
