# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

# DTO クラスは TextDatabase の読み込み時に生成されるため明示的に読み込む
use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor::RankUpService';

my $chosen_index;
my $rank_up_service_mock = mock RankUpService, => (
  track => 1,
  override => [ _choose_ability_index => sub { $chosen_index } ],
);

my sub create_player () {
  PlayerDTO->new(force => 10, intellect => 20, leadership => 30, popular => 40);
}

subtest '武力, 知力, 統率力の中から選ばれた能力値が1上がる' => sub {
  my @cases = (
    { index => 0, name => '武力',   expected => { force => 11, intellect => 20, leadership => 30 } },
    { index => 1, name => '知力',   expected => { force => 10, intellect => 21, leadership => 30 } },
    { index => 2, name => '統率力', expected => { force => 10, intellect => 20, leadership => 31 } },
  );

  for my $case (@cases) {
    $chosen_index = $case->{index};
    my $player = create_player();

    my $name = RankUpService->_ability_grow_with_rank_up($player);

    is $name, $case->{name}, "$case->{name}: 上がった能力値の名前を返す";
    is $player, object {
      call force => $case->{expected}{force};
      call intellect => $case->{expected}{intellect};
      call leadership => $case->{expected}{leadership};
      call popular => 40;
    }, "$case->{name}: 選ばれた能力値だけが上がり, 人望は上がらない";
  }
};

subtest '3つの能力値の中から選ぶ' => sub {
  $rank_up_service_mock->clear_sub_tracking();
  $chosen_index = 0;

  RankUpService->_ability_grow_with_rank_up(create_player());

  is $rank_up_service_mock->sub_tracking->{_choose_ability_index}, [
    hash { field args => [ RankUpService, 3 ]; etc },
  ];
};

done_testing;
