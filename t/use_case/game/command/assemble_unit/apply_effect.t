# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::AssembleUnit';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players player_commands game_date towns units )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここでは誰にどのメッセージを残したかだけを記録する
my %log_messages_of_player_id;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [
    log_with_month => sub ($self, $message) { push $log_messages_of_player_id{ $self->player->id }->@*, $message },
  ],
);

# 部隊のIDは隊長のプレイヤーIDと同じ
my sub store_units (%member_ids_of_unit_id) {
  $db->get_collection('units')->store_all_rows([
    map {
      my $unit_id = $_;
      map { DTOFactory->create(units => { id => $unit_id, name => '虎豹騎', member_id => $_ }) }
        $member_ids_of_unit_id{$unit_id}->@*;
    } sort keys %member_ids_of_unit_id
  ]);
}

my $players_dir = $db->get_collection('players');

# 隊長のいる都市0とは別の都市に滞在させる
my sub store_players (@player_ids) {
  $_->delete() for $players_dir->all_exists_files()->@*;
  $players_dir->file_of_id($_)->store_row( DTOFactory->create(players => { id => $_, town_index => 7 }) ) for @player_ids;
}

my sub create_command (%args) {
  %log_messages_of_player_id = ();

  my $player_dto = DTOFactory->create(players => {
    id         => 'leader',
    town_index => 0,
    ($args{player} // {})->%*,
  });

  AssembleUnit->new(
    player_command => DTOFactory->create(player_commands => {
      ($args{player_command} // {})->%*,
    }),
    command        => CommandDTO->new(id => 28, money_cost => 0, rice_cost => 0, requires_own_town_to_execute => 0),
    player         => CommandExecutorPlayer->new(dto => $player_dto, towns => [ DTOFactory->create(towns => { index => 0, name => '洛陽' }) ]),
    player_logger  => PlayerLogger->new(
      player    => $player_dto,
      game_date => DTOFactory->create(game_date => { month => 3 }),
      time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
    ),
  );
}

subtest '隊員を隊長のいる都市に集める' => sub {
  store_units(leader => [qw( leader member_a member_b )], other => [qw( other other_member )]);
  store_players(qw( leader member_a member_b other other_member ));
  my $command = create_command(player => { contribution => 100 });

  $command->apply_effect();

  is $command->unit_member_of_id, {
    member_a => object { call town_index => 0 },
    member_b => object { call town_index => 0 },
  }, '自分の部隊の隊員だけが対象になる';
  my $player = $command->player;
  is $player->contribution, 110;
  is $player->abilities, object {
    call force      => object { call exp => 0 };
    call intellect  => object { call exp => 0 };
    call leadership => object { call exp => 1 };
    call popular    => object { call exp => 0 };
  }, '隊長の統率力の経験値だけが1上がる';
  is \%log_messages_of_player_id, {
    leader   => ['虎豹騎部隊を洛陽に集合させました。'],
    member_a => ['虎豹騎部隊は隊長の命令により洛陽に集合させられました。'],
    member_b => ['虎豹騎部隊は隊長の命令により洛陽に集合させられました。'],
  };
};

# 放置で削除されたプレイヤーは部隊に残っている
subtest '削除された隊員は無視する' => sub {
  store_units(leader => [qw( leader deleted member )]);
  store_players(qw( leader member ));
  my $command = create_command();

  $command->apply_effect();

  is $command->unit_member_of_id, { member => object { call town_index => 0 } };
  is [ sort keys %log_messages_of_player_id ], [qw( leader member )];
};

done_testing;
