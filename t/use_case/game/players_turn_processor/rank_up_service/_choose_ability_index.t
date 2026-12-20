# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::RankUpService';

subtest '0 以上, 指定した数未満の整数を返す' => sub {
  my %count_of_index;
  for (1 .. 300) {
    $count_of_index{ RankUpService->_choose_ability_index(3) }++;
  }

  is [ sort keys %count_of_index ], [qw( 0 1 2 )], 'すべての候補が選ばれ, 範囲外の値は返らない';
};

subtest '候補が1つの場合は常に0' => sub {
  is [ map { RankUpService->_choose_ability_index(1) } 1 .. 10 ], [ (0) x 10 ];
};

done_testing;
