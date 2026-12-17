# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase';
use constant AbilitiesExpDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player::AbilitiesExp';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor';
use Time::Piece;
use List::Util qw( first );

# 各コマンドの効果と実行条件の詳細はそれぞれの単体テストで確認するため, ここでは農業開発を例に
# コマンドの取り出しから実行, 保存までの流れを確認する

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players towns books game_date player_logs player_commands )]);
my $towns_file = $db->get_collection('towns');
my $player_logs_dir = $db->get_collection('player_logs');
my $player_commands_dir = $db->get_collection('player_commands');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

$db->get_collection('books')->store_all_rows([ DTOFactory->create(books => { index => 0, power => 0 }) ]);

use constant {
  IDLE          => 0,
  DEVELOP_FARM  => 1,
  UNKNOWN       => 9999,
  INITIAL_MONEY => 1000,
};
my $develop_farm_cost =
  ( first { $_->id == DEVELOP_FARM } PerlFileDatabase->database->get_file('commands')->get_all_rows()->@* )->money_cost;

# 知力40, 書物の威力0 なら農業開発の上昇量は乱数によらず必ず 2 になる
my sub create_player (%params) {
  my $intellect_exp = delete $params{intellect_exp} // 0;
  DTOFactory->create(players => {
    id            => 'player',
    name          => '曹操',
    intellect     => 40,
    money         => INITIAL_MONEY,
    country_id    => 1,
    town_index    => 0,
    book_index    => 0,
    idle_turns    => 5,
    abilities_exp => AbilitiesExpDTO->new(
      force      => 0,
      intellect  => $intellect_exp,
      leadership => 0,
      popular    => 0,
      soldier_id => 0,
    ),
    %params,
  });
}

my sub create_command ($command_id) {
  DTOFactory->create(player_commands => { command_id => $command_id });
}

my sub execute ($player, $commands) {
  $towns_file->store_all_rows([
    DTOFactory->create(towns => { index => 0, name => '洛陽', country_id => 1, farm => 100, farm_max => 1000 }),
    DTOFactory->create(towns => { index => 1, name => '長安', country_id => 1, farm => 100, farm_max => 1000 }),
  ]);
  $player_logs_dir->file_of_id($player->id)->delete_all_rows();
  $player_commands_dir->file_of_id($player->id)->store_all_rows($commands);

  my $player_logger = PlayerLogger->new(
    player    => $player,
    game_date => DTOFactory->create(game_date => { month => 3 }),
    time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
  );
  CommandExecutor->execute($player, $player_logger);
}

my sub fetch_commands ($player) {
  $player_commands_dir->file_of_id($player->id)->fetch_all_rows();
}

my sub fetch_farms () {
  [ map { $_->farm } $towns_file->fetch_all_rows()->@* ];
}

# 新しいログが先頭
my sub fetch_log_lines ($player) {
  [ map { $_->line } $player_logs_dir->file_of_id($player->id)->fetch_all_rows()->@* ];
}

subtest '先頭のコマンドを取り出し, 末尾に空のコマンドを追加する' => sub {
  my $player = create_player();

  execute($player, [ map { create_command($_) } IDLE, DEVELOP_FARM, 2 ]);

  is fetch_commands($player), [
    object { call command_id => DEVELOP_FARM },
    object { call command_id => 2 },
    object {
      call command_id => IDLE;
      call $_ => '' for qw( description entered_at extra_1 extra_2 extra_3 extra_4 );
    },
  ];
  is fetch_farms(), [ 100, 100 ], '2番目以降のコマンドは実行されない';
};

subtest 'コマンドを実行する' => sub {
  my $player = create_player();

  execute($player, [ create_command(DEVELOP_FARM) ]);

  is fetch_farms(), [ 102, 100 ], '滞在している都市の変更だけが保存される';
  is $player, object {
    call money         => INITIAL_MONEY - $develop_farm_cost;
    call contribution  => 30;
    call intellect     => 40;
    call abilities_exp => object { call intellect => 1 };
    call idle_turns    => 0;
  }, '費用と効果がプレイヤーに反映され, 放置ターン数は0に戻る';
  is fetch_log_lines($player), [ '3月:洛陽の農業を<font color=red>+2</font>開発しました。(12日10時20分30秒)' ];
};

subtest '経験値がたまると能力値が上がる' => sub {
  my $player = create_player(intellect_exp => 9);

  execute($player, [ create_command(DEVELOP_FARM) ]);

  is $player, object {
    call intellect     => 41;
    call abilities_exp => object { call intellect => 0 };
  };
  is fetch_log_lines($player), [
    '3月:<font color=red>【上昇】</font>:曹操の知力が1上がった！(12日10時20分30秒)',
    '3月:洛陽の農業を<font color=red>+2</font>開発しました。(12日10時20分30秒)',
  ], 'コマンドの結果の後に能力上昇のログが残る';
};

subtest 'コマンドの実行条件を満たさない' => sub {
  my $money = $develop_farm_cost - 1;
  my $player = create_player(money => $money);

  execute($player, [ create_command(DEVELOP_FARM) ]);

  is fetch_farms(), [ 100, 100 ], '都市は変わらない';
  is $player, object {
    call money         => $money;
    call contribution  => 0;
    call abilities_exp => object { call intellect => 0 };
  }, '費用も効果もプレイヤーに反映されない';
  is $player->idle_turns, 0, '失敗しても放置ターン数は0に戻る';
  is fetch_log_lines($player), [ '3月:資金不足で実行できませんでした。(12日10時20分30秒)' ];
  is fetch_commands($player), [ object { call command_id => IDLE } ], '失敗したコマンドも取り除かれる';
};

# 旧版のCGIは空のコマンドの command_id を空文字で保存する
for my $case (
  { name => '何もしない', command_id => IDLE },
  { name => '旧版で保存された空のコマンド', command_id => '' },
) {
  subtest $case->{name} => sub {
    my $player = create_player();

    execute($player, [ create_command($case->{command_id}) ]);

    is $player->idle_turns, 6, '放置ターン数が1増える';
    is $player->money, INITIAL_MONEY, '費用はかからない';
    is fetch_log_lines($player), [ '3月:何も実行しませんでした。(12日10時20分30秒)' ];
  };
}

subtest '存在しないコマンドは例外になる' => sub {
  my $player = create_player();

  like dies { execute($player, [ create_command(UNKNOWN) ]) }, qr/コマンドデータが存在しません/;
};

done_testing;
