# このテストは AI (Claude Code) によって生成されました
use Kasetsu::Base;
use Test2::V0;

# 戦闘中の rand は「上限 * $rand_ratio」を返す. 0 ならダメージは最低値の1, 0.999 なら最大ダメージ - 1 になる
# 一時ファイル名の生成などにも rand が使われるので, それ以外は本来の rand を使う
our $rand_ratio = 0;
BEGIN {
  *CORE::GLOBAL::rand = sub :prototype(;$) {
    return $rand_ratio * ( $_[0] // 1 ) if caller eq 'Kasetsu::UseCase::Game::Command::Battle::Runner::Player';
    @_ ? CORE::rand($_[0]) : CORE::rand();
  };
}

use aliased 'Test::Kasetsu::TextDatabase::DatabaseBuilder';
use aliased 'Test::Kasetsu::TextDatabase::DTOFactory';
use aliased 'Kasetsu::Infrastructure::TextDatabase';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Attacker';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Defender';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::DefenderLogger';
use aliased 'Kasetsu::UseCase::Game::Command::Battle::Runner' => 'BattleRunner';
use Time::Piece;

my ($db, $_temp_files) = DatabaseBuilder->build([qw( players game_date countries weapons )]);
my $_db_mock = mock TextDatabase, => ( override => [ database => sub { $db } ] );

# ログファイルへの書き込みは PlayerLogger の単体テストで確認しているため, ここでは誰にどのメッセージを残したかだけを記録する
my %log_messages_of_player_id;
my $_player_logger_mock = mock PlayerLogger, => (
  override => [ log => sub ($self, $message) { push $log_messages_of_player_id{ $self->player->id }->@*, $message } ],
);

$db->get_collection('weapons')->store_all_rows([
  DTOFactory->create(weapons => { index => 0, name => '素手', power => 0 }),
  DTOFactory->create(weapons => { index => 1, name => '鉄の剣', power => 20 }),
]);

my sub create_runner (%args) {
  %log_messages_of_player_id = ();
  my ($attacker_params, $defender_params) = map { $_ // {} } @args{qw( attacker defender )};

  my $country = DTOFactory->create(countries => { index => 0, id => 1, name => '魏' });
  my %positions = ( $args{positions} // {} )->%*;
  $country->player_id_of_position->$_( $positions{$_} ) for keys %positions;

  # 攻撃力 100, 守備力 0
  my $attacker_dto = DTOFactory->create(players => {
    id               => 'attacker',
    name             => '曹操',
    country_id       => 1,
    force            => 100,
    soldier_count    => 1,
    soldier_training => 0,
    ($attacker_params->{dto} // {})->%*,
  });
  $attacker_dto->abilities_exp->soldier_id( $attacker_params->{soldier_id} // 0 );

  # 攻撃力 50, 守備力 10
  my $defender_dto = DTOFactory->create(players => {
    id               => 'defender',
    name             => '孫権',
    force            => 50,
    soldier_count    => 1000,
    soldier_training => 25,
    ($defender_params->{dto} // {})->%*,
  });
  $defender_dto->abilities_exp->soldier_id( $defender_params->{soldier_id} // 0 );
  my $defender = Defender->new(dto => $defender_dto, is_wall => $defender_params->{is_wall} // 0);

  my %logger_params = (
    game_date => DTOFactory->create(game_date => { month => 3 }),
    time      => Time::Piece->strptime('2026-12-12 10:20:30', '%Y-%m-%d %H:%M:%S'),
  );
  BattleRunner->new(
    attacker        => Attacker->new(player => CommandExecutorPlayer->new(dto => $attacker_dto, towns => []), countries => [$country]),
    attacker_logger => PlayerLogger->new(player => $attacker_dto, %logger_params),
    defender        => $defender,
    defender_logger => DefenderLogger->new(player => $defender, %logger_params),
  );
}

# 攻撃側の兵士は1人なので, 1ラウンド目で守備側の反撃を受けて負ける. 守備側の損害が攻撃側の与えたダメージになる
# 乱数の比率が 0.999 なので, ダメージは最大ダメージ - 1
my sub first_round_damage (%args) {
  local $rand_ratio = 0.999;
  create_runner(%args)->run()->{defender_casualties};
}

subtest 'ダメージ' => sub {
  is first_round_damage(), 10, '最大ダメージは (攻撃力 100 - 守備力 10) / 8 = 11';
  is first_round_damage(attacker => { dto => { weapon_index => 1 } }), 12, '武器の攻撃力が加わる: (120 - 10) / 8 = 13';
  is first_round_damage(attacker => { soldier_id => 1 }), 11, '弓兵は攻撃力 +10: (110 - 10) / 8 = 12';
  is first_round_damage(attacker => { soldier_id => 5, dto => { intellect => 80 } }), 20,
    '神鬼兵は知力が攻撃力に加わる: (180 - 10) / 8 = 21';
  is first_round_damage(defender => { soldier_id => 2 }), 8, '護衛兵は守備力 +15: (100 - 25) / 8 = 9';
  is first_round_damage(defender => { dto => { soldier_training => 500 } }), 1, '守備力 200 が攻撃力を上回っても1ダメージは与える';

  local $rand_ratio = 0;
  is create_runner()->run()->{defender_casualties}, 1, '乱数が0でも1ダメージは与える';
};

subtest '役職による攻撃力の加算' => sub {
  is first_round_damage(positions => { great_general => 'attacker' }), 11, '大将軍は兵種によらず +10';
  is first_round_damage(positions => { archer_general => 'attacker' }, attacker => { soldier_id => 1 }), 12,
    '弓将軍が弓兵を率いると +10: (120 - 10) / 8 = 13';
  is first_round_damage(positions => { archer_general => 'attacker' }), 10, '弓将軍でも弓兵以外なら加算しない';
  is first_round_damage(positions => { cavalry_general => 'attacker' }, attacker => { soldier_id => 3 }), 14,
    '騎馬将軍が騎馬兵を率いると +10: 騎馬兵 +20 と合わせて (130 - 10) / 8 = 15';
  is first_round_damage(positions => { infantry_general => 'attacker' }), 11, '歩兵将軍は雑兵を率いると +10';
};

subtest '勝敗と損害' => sub {
  local $rand_ratio = 0.999;
  # 1ラウンドに攻撃側は10, 守備側は (50 - 0) / 8 = 6 の上限から5のダメージを与える
  my $result = create_runner(attacker => { dto => { soldier_count => 30 } }, defender => { dto => { soldier_count => 25 } })->run();
  is $result, { result => 'win', attacker_casualties => 10, defender_casualties => 25 }, '守備側の兵が0になれば勝ち';

  $result = create_runner(attacker => { dto => { soldier_count => 10 } }, defender => { dto => { soldier_count => 1000 } })->run();
  is $result, { result => 'lose', attacker_casualties => 10, defender_casualties => 20 }, '攻撃側の兵が0になれば負け';

  local $rand_ratio = 0;
  $result = create_runner(attacker => { dto => { soldier_count => 100 } }, defender => { dto => { soldier_count => 100 } })->run();
  is $result, { result => 'lose', attacker_casualties => 50, defender_casualties => 50 }, '50ラウンドで決着しなければ負け';
  is scalar $log_messages_of_player_id{attacker}->@*, 50;
};

subtest 'ログ' => sub {
  local $rand_ratio = 0.999;
  create_runner(attacker => { dto => { soldier_count => 12 } }, defender => { dto => { soldier_count => 15 } })->run();

  my @messages = (
    'ターン<font color=red>0</font>:曹操 雑兵 7人 ↓(-5) |孫権 雑兵 5人 ↓(-10)',
    'ターン<font color=red>1</font>:曹操 雑兵 7人 ↓(-0) |孫権 雑兵 0人 ↓(-5)',
  );
  is \%log_messages_of_player_id, { attacker => \@messages, defender => \@messages }, '毎ラウンドのログを両者に残す';

  create_runner(defender => { is_wall => 1 })->run();
  is [ keys %log_messages_of_player_id ], ['attacker'], '城壁にはログを残さない';
};

done_testing;
