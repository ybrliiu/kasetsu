# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

# DTO クラスは TextDatabase の読み込み時に生成されるため明示的に読み込む
use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::SalaryReceiver';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::PlayerWithRank';

my $country_income = 0;
my $max_salary = 99999;
my $_mock = mock SalaryReceiver, => (
  override => [
    _calc_country_money_income => sub { $country_income },
  ],
);
my $_player_with_rank_mock = mock PlayerWithRank, => (
  override => [ calc_max_salary => sub { $max_salary } ],
);

my sub create_player ($contribution) {
  PlayerDTO->new(contribution => $contribution, money => 500, rice => 700);
}

subtest '国の収入を貢献値の割合で分配し, 貢献値 * 1.3 を加えた額を金として受け取る' => sub {
  $country_income = 1000;
  my $player = create_player(100);

  SalaryReceiver->receive_salary_in_money(
    player => $player,
    towns => [],
    total_player_contribution_of_country => 400,
  );

  # 1000 * 100 / 400 + 100 * 1.3 = 250 + 130
  is $player->money, 500 + 380, '所持金に加算される';
  is $player->rice, 700, '米は変わらない';
};

subtest '給料は最大支給額を超えない' => sub {
  $country_income = 100000;
  $max_salary = 1000;
  my $player = create_player(100);

  SalaryReceiver->receive_salary_in_money(
    player => $player,
    towns => [],
    total_player_contribution_of_country => 100,
  );

  is $player->money, 500 + 1000;

  $max_salary = 99999;
};

subtest '貢献値が0なら給料も0' => sub {
  $country_income = 1000;
  my $player = create_player(0);

  SalaryReceiver->receive_salary_in_money(
    player => $player,
    towns => [],
    total_player_contribution_of_country => 400,
  );

  is $player->money, 500;
};

done_testing;
