# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

# 1ラウンドに与えるダメージを固定するため, 戦闘中の rand は常に 0 を返す (ダメージは最低値の1になる)
# 一時ファイル名の生成などにも rand が使われるので, それ以外は本来の rand を使う
BEGIN {
  *CORE::GLOBAL::rand = sub :prototype(;$) {
    return 0 if caller eq 'Kasetsu::UseCase::Game::Command::Battle::Runner::Player';
    @_ ? CORE::rand($_[0]) : CORE::rand();
  };
}

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Battle';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw(
  players player_commands game_date towns countries town_defenders weapons game_log game_summary_log
)]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここでは誰にどのメッセージを残したかだけを記録する
# 月付きのログは先頭に [月] を付けて区別する
my %log_messages_of_player_id;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [
    log            => sub ($self, $message) { push $log_messages_of_player_id{ $self->player->id }->@*, $message },
    log_with_month => sub ($self, $message) { push $log_messages_of_player_id{ $self->player->id }->@*, "[月]$message" },
  ],
);

my $game_ym = sprintf '%02d年%02d月', IndexIni->YEAR_OF_GAME_START + 2, 3;

$db->get_collection('weapons')->store_all_rows([ DTOFactory->create(weapons => { index => 0, name => '素手', power => 0 }) ]);

# 曹操は魏の許昌から, 隣の呉の濮陽へ攻め込む
my sub create_command (%args) {
  %log_messages_of_player_id = ();
  $_->delete_all_rows() for map { $db->get_collection($_) } qw( game_log game_summary_log );
  $_->delete() for $db->get_collection('players')->all_exists_files()->@*;

  $db->get_collection('towns')->store_all_rows([
    DTOFactory->create(towns => { index => 0, name => '許昌', country_id => 1, x => 1, y => 1 }),
    DTOFactory->create(towns => {
      index      => 1,
      name       => '濮陽',
      country_id => 2,
      x          => 2,
      y          => 1,
      farm       => 100,
      business   => 100,
      farmer     => 1000,
      technology => 100,
      loyalty    => 50,
      ($args{town} // {})->%*,
    }),
    DTOFactory->create(towns => { index => 2, name => '建業', country_id => $args{other_town_country_id} // 2, x => 5, y => 5 }),
  ]);
  $db->get_collection('countries')->store_all_rows([
    DTOFactory->create(countries => { index => 0, id => 1, name => '魏', months_since_founding => 99 }),
    DTOFactory->create(countries => { index => 1, id => 2, name => '呉', months_since_founding => 99 }),
  ]);

  # 守備している武将
  my @defenders = ($args{defenders} // [])->@*;
  $db->get_collection('town_defenders')->store_all_rows([
    map {
      DTOFactory->create(town_defenders => {
        player_id => $_->{id}, player_name => $_->{name}, town_index => $_->{town_index} // 1, player_country_id => 2,
      })
    } @defenders
  ]);
  for my $defender (@defenders) {
    $db->get_collection('players')->file_of_id($defender->{id})->store_row(DTOFactory->create(players => {
      country_id => 2,
      town_index => 1,
      $defender->%*,
    }));
  }

  # 攻撃力 100, 守備力 0
  my $player_dto = DTOFactory->create(players => {
    id               => 'attacker',
    name             => '曹操',
    country_id       => 1,
    town_index       => 0,
    force            => 100,
    soldier_count    => 10,
    soldier_training => 0,
    contribution     => 0,
    ($args{player} // {})->%*,
  });

  Battle->new(
    # 攻め込む都市は extra_3 に保存されている
    player_command => DTOFactory->create(player_commands => { extra_3 => 1 }),
    command        => CommandDTO->new(id => 30, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => $db->get_collection('towns')->fetch_all_rows()),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { elapsed_year => 2, month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

my sub fetch_lines ($collection_name) {
  [ map { $_->line =~ s/\(12日10時20分30秒\)$//r } $db->get_collection($collection_name)->fetch_all_rows()->@* ];
}

subtest '城壁' => sub {
  subtest '勝つと都市を占領し, 守備につく' => sub {
    my $command = create_command(town => { wall => 3, wall_durability => 300 });

    $command->apply_effect();

    my ($player, $town) = ($command->player, $command->town_to_invade);
    is $player->soldier_count, 8, '1ラウンドに1人ずつ減る';
    is $player->town_index, 1, '占領した都市に移る';
    is $player->contribution, 71, '攻め込んだ 20 + 倒した城壁の兵数 3 / 2 + 占領 50';
    is $player->abilities_exp->battle_win_count, 1;
    is $player->abilities->force->exp, 1, '武力の経験値が上がる';

    is $town, object {
      call country_id      => 1;
      call wall            => 0;
      call wall_durability => 0;
      call farm            => 80;
      call business        => 80;
      call farmer          => 800;
      call technology      => 80;
      call loyalty         => 40;
    }, '占領した都市は内政値が 0.8 倍になる';
    is $command->town_defenders, [ object { call player_id => 'attacker'; call town_index => 1 } ];
    ok !$command->is_country_destroyed, '呉には建業が残っている';

    is \%log_messages_of_player_id, {
      attacker => [
        '[月]魏国の曹操は濮陽へ攻め込みました！',
        'ターン<font color=red>0</font>:曹操 雑兵 9人 ↓(-1) |城壁 雑兵 2人 ↓(-1)',
        'ターン<font color=red>1</font>:曹操 雑兵 8人 ↓(-1) |城壁 雑兵 1人 ↓(-1)',
        'ターン<font color=red>2</font>:曹操 雑兵 8人 ↓(-0) |城壁 雑兵 0人 ↓(-1)',
        '<font color=blue>濮陽</font>を手に入れた！<font color=red>51</font>の貢献値を得ました！',
      ],
    }, '城壁にはログを残さない';
    is fetch_lines('game_log'), [
      "<font color=blue>【支配】</font>[${game_ym}]魏国の曹操は濮陽を支配しました。",
      '魏国の曹操は濮陽へ攻め込みました！',
    ];
    is fetch_lines('game_summary_log'), [ "<strong><font color=blue>【支配】</font>[${game_ym}]魏国の曹操は濮陽を支配しました。</strong>" ];
  };

  subtest '国の最後の都市を占領すると国が滅亡する' => sub {
    my $command = create_command(town => { wall => 1 }, other_town_country_id => 0);

    $command->apply_effect();

    ok $command->is_country_destroyed;
    is [ map { $_->id } $command->countries->@* ], [1];
    my $message = "<font color=red>【滅亡】</font>[${game_ym}]呉国は滅亡しました。。";
    is fetch_lines('game_log')->[0], $message;
    is fetch_lines('game_summary_log')->[0], "<strong>${message}</strong>";
  };

  subtest '無所属の都市を占領しても滅亡は起きない' => sub {
    my $command = create_command(town => { wall => 1, country_id => 0 });

    $command->apply_effect();

    is $command->town_to_invade->country_id, 1;
    ok !$command->is_country_destroyed;
    is [ map { $_->id } $command->countries->@* ], [1, 2];
  };

  subtest '負けると城壁の兵数と耐久力が減る' => sub {
    my $command = create_command(player => { soldier_count => 3 }, town => { wall => 100, wall_durability => 300 });

    $command->apply_effect();

    my ($player, $town) = ($command->player, $command->town_to_invade);
    is $player->soldier_count, 0;
    is $player->town_index, 0;
    is $player->contribution, 21, '攻め込んだ 20 + 倒した城壁の兵数 3 / 2';
    is $player->abilities_exp->battle_win_count, 0;
    is $player->abilities->force->exp, 1, '負けても武力の経験値は上がる';

    is $town, object {
      call country_id      => 2;
      call wall            => 97;
      call wall_durability => 299; # 倒した城壁の兵数 3 / 2 だけ減る
    };
    is $command->town_defenders, [];

    is $log_messages_of_player_id{attacker}[-1], '曹操は城壁に敗北した。。<font color=red>1</font>の貢献を得ました。';
    is fetch_lines('game_log')->[0], '<font color=red>【敗北】</font>曹操は城壁に敗北しました。。';
    is fetch_lines('game_summary_log'), [];
  };

  subtest '耐久力は0未満にならない' => sub {
    my $command = create_command(player => { soldier_count => 3 }, town => { wall => 100, wall_durability => 0 });

    $command->apply_effect();

    is $command->town_to_invade->wall_durability, 0;
  };
};

subtest '守備している武将' => sub {
  # 攻撃力 0 なので, 曹操に与えるダメージも1
  my %defender = (id => 'defender', name => '孫権', force => 0, soldier_training => 0, contribution => 5);

  subtest '勝つと守備から外れる' => sub {
    my $command = create_command(
      town      => { wall => 3 },
      defenders => [ { %defender, soldier_count => 2 }, { id => 'second', name => '周瑜' }, { id => 'other', name => '陸遜', town_index => 2 } ],
    );

    $command->apply_effect();

    my ($player, $defender) = ($command->player, $command->defender);
    is $player->soldier_count, 9;
    is $player->town_index, 0, '城壁が残っているので占領はしない';
    is $player->contribution, 51, '攻め込んだ 20 + 倒した兵数 2 / 2 + 勝利 30';
    is $player->abilities_exp->battle_win_count, 1;
    is $defender->soldier_count, 0;
    is $defender->contribution, 5, '倒した兵数 1 / 2 は切り捨てられる';

    is $command->town_to_invade, object { call country_id => 2; call wall => 3 };
    is [ map { $_->player_id } $command->town_defenders->@* ], [qw( second other )], '先頭の武将だけが外れる';

    my @round_messages = (
      'ターン<font color=red>0</font>:曹操 雑兵 9人 ↓(-1) |孫権 雑兵 1人 ↓(-1)',
      'ターン<font color=red>1</font>:曹操 雑兵 9人 ↓(-0) |孫権 雑兵 0人 ↓(-1)',
    );
    is \%log_messages_of_player_id, {
      attacker => [
        '[月]魏国の曹操は濮陽へ攻め込みました！',
        @round_messages,
        '曹操は孫権を倒した！<font color=blue>31</font>の貢献を得ました。',
      ],
      defender => [
        '[月]魏国の曹操は孫権と戦闘しました！',
        @round_messages,
        '孫権は曹操に敗北した。。<font color=red>0</font>の貢献を得ました。',
      ],
    }, '守備側にも毎ラウンドのログを残す';
    is fetch_lines('game_log'), [
      '<font color=blue>【勝利】</font>曹操は孫権を倒しました！',
      '魏国の曹操は濮陽へ攻め込みました！',
    ];
  };

  subtest '負けると守備側の貢献値が上がる' => sub {
    my $command = create_command(player => { soldier_count => 2 }, defenders => [ { %defender, soldier_count => 10 } ]);

    $command->apply_effect();

    my ($player, $defender) = ($command->player, $command->defender);
    is $player->soldier_count, 0;
    is $player->contribution, 21, '攻め込んだ 20 + 倒した兵数 2 / 2';
    is $player->abilities_exp->battle_win_count, 0;
    is $defender->soldier_count, 8;
    is $defender->contribution, 36, '5 + 倒した兵数 2 / 2 + 勝利 30';
    is [ map { $_->player_id } $command->town_defenders->@* ], ['defender'];

    is $log_messages_of_player_id{attacker}[-1], '曹操は孫権に敗北した。。<font color=red>1</font>の貢献を得ました。';
    is $log_messages_of_player_id{defender}[-1], '孫権は曹操を倒した！<font color=blue>31</font>の貢献を得ました。';
    is fetch_lines('game_log')->[0], '<font color=red>【敗北】</font>曹操は孫権に敗北しました。。';
  };
};

done_testing;
