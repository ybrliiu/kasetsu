# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::PlayersUpdater::RankUpService';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( player_logs )]);
my $player_logs_dir = $db->get_collection('player_logs');
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

my $_index_ini_mock = mock IndexIni, => (
  override => [
    POINTS_TO_NEXT_RANK => sub { 100 },
    RANKS => sub { [qw( 階級0 階級1 階級2 階級3 )] },
  ],
);

# 昇格時に上がる能力値は _ability_grow_with_rank_up の単体テストで確認するため, ここでは武力に固定する
my $_rank_up_service_mock = mock RankUpService, => (
  override => [ _choose_ability_index => sub { 0 } ],
);

my $time = Time::Piece->new(1767500000);

my sub create_player (%params) {
  my $player = PlayerDTO->new(id => 'player', force => 10, intellect => 20, leadership => 30, %params);
  # ログファイルが存在しないと追記できないため空のファイルを用意する
  my $log_path = $player_logs_dir->file_of_id($player->id)->path;
  open my $fh, '>', $log_path or die $!;
  close $fh;
  $player;
}

my sub try_rank_up ($player, $month = 1) {
  my $player_logger = PlayerLogger->new(
    player    => $player,
    game_date => GameDateDTO->new(month => $month),
    time      => $time,
  );
  RankUpService->try_rank_up($player, $player_logger);
}

# 新しいログが先頭
my sub fetch_log_lines ($player) {
  [ map { $_->line } $player_logs_dir->file_of_id($player->id)->fetch_all_rows()->@* ];
}

subtest '貢献値を階級値に加算し, 貢献値は0になる' => sub {
  my $player = create_player(rank_points => 30, contribution => 50);

  try_rank_up($player);

  is $player, object {
    call rank_points => 80;
    call contribution => 0;
  };
};

subtest '1階級分たまっていなければ昇格しない' => sub {
  my $player = create_player(rank_points => 0, contribution => 99);

  try_rank_up($player);

  is $player, object {
    call force => 10;
    call intellect => 20;
    call leadership => 30;
  }, '能力値は上がらない';
  is fetch_log_lines($player), [], 'ログは残らない';
};

subtest 'ちょうど1階級分たまると昇格する' => sub {
  my $player = create_player(rank_points => 0, contribution => 100);

  try_rank_up($player);

  is $player->force, 11, '能力値が上がる';
  is fetch_log_lines($player), [
    match qr/^1月:【<font color=red>昇格<\/font>】階級1になった！給与の最大支給額が<font color=red>1150<\/font>になった！\(\d{2}日\d{2}時\d{2}分\d{2}秒\)$/,
    match qr/^1月:【<font color=red>昇格<\/font>】武力が1上がりました！\(\d{2}日\d{2}時\d{2}分\d{2}秒\)$/,
  ], '上がった能力値, 新しい階級と最大支給額がログに残る';
};

subtest '前回の昇格からの端数も含めて判定する' => sub {
  # 端数 50 + 60 = 110
  my $player = create_player(rank_points => 150, contribution => 60);

  try_rank_up($player);

  is $player->force, 11, '能力値が上がる';
  is $player->rank_points, 210;
  is fetch_log_lines($player)->[0], match qr/階級2になった！給与の最大支給額が<font color=red>1300<\/font>になった！/;
};

subtest '一度に複数階級分たまっても能力値が上がるのは1回' => sub {
  my $player = create_player(rank_points => 0, contribution => 250);

  try_rank_up($player);

  is $player->force, 11, '能力値は1だけ上がる';
  is fetch_log_lines($player)->[0], match qr/階級2になった！給与の最大支給額が<font color=red>1300<\/font>になった！/, 'ログには最終的な階級が残る';
};

subtest 'ログには現在の月が残る' => sub {
  my $player = create_player(rank_points => 0, contribution => 100);

  try_rank_up($player, 7);

  is fetch_log_lines($player), [ match(qr/^7月:/), match(qr/^7月:/) ];
};

done_testing;
