# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

# DTO クラスは TextDatabase の読み込み時に生成されるため明示的に読み込む
use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor';

my sub create_player ($country_id, $contribution) {
  PlayerDTO->new(country_id => $country_id, contribution => $contribution);
}

subtest '国ごとに貢献値を合計する' => sub {
  my $players = [
    create_player(1, 100),
    create_player(1, 300),
    create_player(2, 50),
    create_player(3, 0),
  ];

  is PlayersTurnProcessor->_calc_total_player_contribution_of_countries($players), +{
    1 => 400,
    2 => 50,
    3 => 0,
  };
};

subtest 'プレイヤーがいない場合は空' => sub {
  is PlayersTurnProcessor->_calc_total_player_contribution_of_countries([]), +{};
};

done_testing;
