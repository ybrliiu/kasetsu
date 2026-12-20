package Kasetsu::Controller::Web::Visitor::Index;
use Kasetsu::Base;
use aliased 'Kasetsu::UseCase::Game::MonthProcessor';
use aliased 'Kasetsu::UseCase::Game::PlayersTurnProcessor';

install_method root => [], HashRef, sub ($class) {
  return +{
  };
};

1;

__END__

そもそも Game::Index じゃなくて Visitor::Index じゃね?

UseCase::Visitor::Index
- fetch_game_date
- calc_miniutes_until_next_month
- fetch_game_logs
- fetch_game_summary_logs
- fetch_player_turn_logs
UseCase::Visitor::Index::AccessCounter

必要変数
  new_date -> game_date  => '',
  next_time -> minutes_until_next_month => '',
  total_count -> アクセスカウント機能 UseCase実装して参照
  S_MES -> game_log 取得してきて表示
  D_MES -> game_summary_log 取得してきて表示
  ACT_MES -> player_turn_log 取得してきて表示
  $_id, $_pass CGI::Sessionで管理, 送信
  GAME_TITLE -> game_title => '',
  ENTRY_MAX -> from index.ini renameして利用
  TABLE_C, TD_C2, TD_C1 -> from index.ini View用の設定に切り分けてそこから別名をつけ、まとめてimportが良い
  $mess -> 不明 ナニコレ

