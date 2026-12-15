package Kasetsu::UseCase::Game::CommandExecuter;
use Kasetsu::Base;
use namespace::autoclean;

use constant GameDateDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::GameDate';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use Time::Piece;

install_method execute => +{
  player => InstanceOf[PlayerDTO],
  game_date => InstanceOf[GameDateDTO],
  time => InstanceOf['Time::Piece'],
}, Any, sub ($self, $args) {
  my ($player, $game_date, $time) = @$args{qw( player game_date time )};

};

1;

__END__

PlayerUpdater のプライベートメソッドにすべき場所する

Executer は Executor が正しい 他クラス含め rename

log_player は UseCase::Game::PlayerLogger に移動 has player, game_date, time で log メソッドでログる PlayerLogger->log($msg)
PerlData で command のモデルを作成 [ +{ requires_country, money_cost, rice_cost, name_ja, category, requires_input, requires_condition }, ... ]
 command category のモデルも作成?

1. [ ] player_commands から先頭のデータを shift して読み取り, 空のコマンドデータをpush (ここは後々Coreに移してもいいかも)
2. [ ] command id に対応する処理を呼び出し
Game::Command:: 以下に作成 共通モジュールつくって requires_country, cost をチェックして実行 has command_dto method execute

コマンド実装リスト
- [ ] 何もしない
- [ ] 農業開発
- [ ] 商業発展
- [ ] 技術開発
- [ ] 城壁強化
- [ ] 城壁耐久力強化
- [ ] 米施し
- [ ] 徴兵
- [ ] 兵士訓練
- [ ] 城の守備
- [ ] 戦争
- [ ] 登用
- [ ] 能力強化
- [ ] 米売買
- [ ] 武器購入
- [ ] 書物購入
- [ ] 移動
- [ ] 集合
- [ ] 仕官
