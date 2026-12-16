package Kasetsu::UseCase::Game::Command::Idle;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::Config::GlobalVars::DescriptiveAlias::IndexIni';

install_method apply_effect => [], Any, sub ($self) {
  $self->player->idle_turns( $self->player->idle_turns + 1 );
  $self->player_logger->log_with_month("何も実行しませんでした。");
};

install_method store => [], Any, sub ($self) {
  if ( $self->player->idle_turns > IndexIni->MAX_IDLE_TURN ) {
    # XXX: ここで削除してしまうとCommandExecutorの player 書き込み処理でエラーになるので何らかしらの対策が必要
    # XXX: この部分は PlayersUpdater にまかせるのが良さそうか
    # unlink("./charalog/main/$kid\.cgi");
    # unlink("./charalog/log/$kid\.cgi");
    # unlink("./charalog/command/$kid\.cgi");
    # &MAP_LOG("[放置]：$knameは削除されました。");
  }
};

with 'Kasetsu::UseCase::Game::Command::Role';

__PACKAGE__->meta->make_immutable;

1;
