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
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Battle';
use Time::Piece;
use List::Util qw( first );

my ($db, $_temp_files) = DatabaseBuilder->build([qw(
  players player_commands game_date towns countries town_defenders weapons game_log game_summary_log
)]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# ログは apply_effect のテストで確認しているので, ここでは何もしない
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log => sub { }, log_with_month => sub { } ],
);

$db->get_collection('weapons')->store_all_rows([ DTOFactory->create(weapons => { index => 0, name => '素手', power => 0 }) ]);

my ($towns_file, $countries_file, $town_defenders_file, $players_dir) =
  map { $db->get_collection($_) } qw( towns countries town_defenders players );

# 曹操は魏の許昌から, 隣の呉の濮陽へ攻め込む
my sub create_command (%args) {
  $_->delete() for $players_dir->all_exists_files()->@*;

  $towns_file->store_all_rows([
    DTOFactory->create(towns => { index => 0, name => '許昌', country_id => 1, x => 1, y => 1 }),
    DTOFactory->create(towns => { index => 1, name => '濮陽', country_id => 2, x => 2, y => 1, wall => 3, ($args{town} // {})->%* }),
    DTOFactory->create(towns => { index => 2, name => '建業', country_id => $args{other_town_country_id} // 2, x => 5, y => 5 }),
  ]);
  $countries_file->store_all_rows([
    DTOFactory->create(countries => { index => 0, id => 1, name => '魏', months_since_founding => 99 }),
    DTOFactory->create(countries => { index => 1, id => 2, name => '呉', months_since_founding => 99 }),
  ]);

  my @defenders = ($args{defenders} // [])->@*;
  $town_defenders_file->store_all_rows([
    ( map { DTOFactory->create(town_defenders => { player_id => $_->{id}, player_name => '-', town_index => 1, player_country_id => 2 }) } @defenders ),
    DTOFactory->create(town_defenders => { player_id => 'other', player_name => '陸遜', town_index => 2, player_country_id => 2 }),
  ]);
  $players_dir->file_of_id($_->{id})->store_row( DTOFactory->create(players => { country_id => 2, town_index => 1, $_->%* }) )
    for @defenders;

  my $player_dto = DTOFactory->create(players => {
    id            => 'attacker',
    name          => '曹操',
    country_id    => 1,
    town_index    => 0,
    force         => 100,
    soldier_count => 10,
    ($args{player} // {})->%*,
  });

  my $command = Battle->new(
    player_command => DTOFactory->create(player_commands => { extra_3 => 1 }),
    command        => CommandDTO->new(id => 30, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => $towns_file->fetch_all_rows()),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
  $command->apply_effect();
  $command->store();
  return $command;
}

my sub fetch_town ($index) { first { $_->index == $index } $towns_file->fetch_all_rows()->@* }
my sub fetch_defender_ids () { [ map { $_->player_id } $town_defenders_file->fetch_all_rows()->@* ] }
my sub fetch_country_ids () { [ map { $_->id } $countries_file->fetch_all_rows()->@* ] }

subtest '城壁に勝つと, 占領した都市と守備を保存する' => sub {
  create_command();

  is fetch_town(1), object { call country_id => 1; call wall => 0 };
  is fetch_defender_ids(), [qw( attacker other )];
  is fetch_country_ids(), [1, 2], '国は滅亡していない';
};

subtest '国が滅亡すると国一覧も保存する' => sub {
  create_command(other_town_country_id => 0);

  is fetch_country_ids(), [1];
};

subtest '城壁に負けると, 城壁の兵数と耐久力だけを保存する' => sub {
  create_command(player => { soldier_count => 3 }, town => { wall => 100, wall_durability => 300 });

  is fetch_town(1), object { call country_id => 2; call wall => 97; call wall_durability => 299 };
  is fetch_defender_ids(), ['other'];
  is fetch_country_ids(), [1, 2];
};

subtest '守備している武将に勝つと, 守備兵と守備一覧を保存する' => sub {
  create_command(defenders => [ { id => 'defender', soldier_count => 2, contribution => 5 } ]);

  is $players_dir->file_of_id('defender')->fetch_row(), object { call soldier_count => 0; call contribution => 5 };
  is fetch_defender_ids(), ['other'];
  is fetch_town(1), object { call country_id => 2; call wall => 3 }, '都市は変わらない';
};

subtest '守備している武将に負けると, 守備兵だけを保存する' => sub {
  create_command(player => { soldier_count => 2 }, defenders => [ { id => 'defender', soldier_count => 10, contribution => 5 } ]);

  is $players_dir->file_of_id('defender')->fetch_row(), object { call soldier_count => 8; call contribution => 36 };
  is fetch_defender_ids(), [qw( defender other )];
};

done_testing;
