# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Move';
use Time::Piece;

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここではメッセージだけを記録する
my @log_messages;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log_with_month => sub ($self, $message) { push @log_messages, $message } ],
);

# プレイヤーは洛陽に滞在している. それ以外の都市名は洛陽から見た位置
my @town_positions = (
  [ '洛陽',            5, 5 ],
  [ '右',              6, 5 ],
  [ '左',              4, 5 ],
  [ '上',              5, 4 ],
  [ '下',              5, 6 ],
  [ '右下',            6, 6 ],
  [ '左上',            4, 4 ],
  [ '右に2つ',         7, 5 ],
  [ '下に2つ',         5, 7 ],
  [ '右に1つ下に2つ',  6, 7 ],
);
my %town_index_of_name = map { $town_positions[$_][0] => $_ } 0 .. $#town_positions;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( towns )]);
my $towns_file = $db->get_collection('towns');
$towns_file->store_all_rows([
  map {
    my ($name, $x, $y) = $town_positions[$_]->@*;
    DTOFactory->create(towns => { index => $_, name => $name, x => $x, y => $y });
  } 0 .. $#town_positions
]);

# プレイヤーは国1に所属している
my sub create_command ($destination_name, %player_params) {
  @log_messages = ();

  my $player_dto = DTOFactory->create(players => {
    id           => 'player',
    country_id   => 1,
    contribution => 100,
    town_index   => $town_index_of_name{洛陽},
    %player_params,
  });

  Move->new(
    towns_file     => $towns_file,
    countries      => [ DTOFactory->create(countries => { id => 1, name => '魏' }) ],
    # 移動先の都市は extra_3 に保存されている
    player_command => DTOFactory->create(player_commands => { extra_3 => $town_index_of_name{$destination_name} }),
    command        => CommandDTO->new(id => 20),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => $towns_file->fetch_all_rows()),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 1 }),
      time      => Time::Piece->new(1767500000),
    ),
  );
}

subtest '隣の都市に移動すると貢献値と統率力の経験値が上がり, ログが残る' => sub {
  my $command = create_command('右');

  $command->apply_effect();

  my $player = $command->player;
  is $player->town_index, $town_index_of_name{右}, '移動先の都市に滞在する';
  is $player->contribution, 120, '貢献値が20上がる';
  is $player->abilities, object {
    call force      => object { call exp => 0 };
    call intellect  => object { call exp => 0 };
    call leadership => object { call exp => 1 };
    call popular    => object { call exp => 0 };
  }, '統率力の経験値だけが1上がる';
  is \@log_messages, ['右へ移動しました。'];
};

subtest '縦横と斜めに隣り合う都市へ移動できる' => sub {
  for my $name (qw( 右 左 上 下 右下 左上 )) {
    my $command = create_command($name);
    $command->apply_effect();
    is $command->player->town_index, $town_index_of_name{$name}, $name;
  }
};

subtest '隣り合っていない都市へは移動できない' => sub {
  for my $name (qw( 洛陽 右に2つ 下に2つ 右に1つ下に2つ )) {
    subtest $name => sub {
      my $command = create_command($name);

      $command->apply_effect();

      my $player = $command->player;
      is $player->town_index, $town_index_of_name{洛陽}, '滞在している都市は変わらない';
      is $player->contribution, 100, '貢献値は上がらない';
      is $player->abilities->leadership->exp, 0, '統率力の経験値は上がらない';
      is \@log_messages, ["${name}へ移動できません。現在位置:洛陽"];
    };
  }
};

subtest '無所属のプレイヤーは移動しても貢献値が上がらない' => sub {
  my $command = create_command('右', country_id => 0);

  $command->apply_effect();

  my $player = $command->player;
  is $player->town_index, $town_index_of_name{右}, '移動はできる';
  is $player->contribution, 100, '貢献値は上がらない';
  is $player->abilities->leadership->exp, 1, '統率力の経験値は上がる';
};

subtest '所属している国が滅亡していると移動しても貢献値が上がらない' => sub {
  my $command = create_command('右', country_id => 2);

  $command->apply_effect();

  my $player = $command->player;
  is $player->town_index, $town_index_of_name{右}, '移動はできる';
  is $player->contribution, 100, '貢献値は上がらない';
  is $player->abilities->leadership->exp, 1, '統率力の経験値は上がる';
};

done_testing;
