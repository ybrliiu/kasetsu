# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';

use aliased 'Kasetsu::UseCase::Game::PlayersUpdater';

my sub create_player ($country_id, $contribution) {
  DTOFactory->create(players => +{ country_id => $country_id, contribution => $contribution });
}

subtest '国ごとに貢献値を合計する' => sub {
  my $players = [
    create_player(1, 100),
    create_player(1, 300),
    create_player(2, 50),
    create_player(3, 0),
  ];

  is PlayersUpdater->calc_total_player_contribution_of_countries($players), +{
    1 => 400,
    2 => 50,
    3 => 0,
  };
};

subtest 'プレイヤーがいない場合は空' => sub {
  is PlayersUpdater->calc_total_player_contribution_of_countries([]), +{};
};

done_testing;
