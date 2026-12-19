package Kasetsu::UseCase::Game::Command::Role;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use Kasetsu::Infrastructure::PerlFileDatabase;
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';
use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerCommandDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::PlayerCommand';

use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use constant PlayerLogger => 'Kasetsu::UseCase::Game::PlayerLogger';

requires qw( apply_effect ); # store も定義されているなら呼び出される

has command => (
  is       => 'ro',
  isa      => InstanceOf[CommandDTO],
  required => 1,
);

has player_command => (
  is       => 'ro',
  isa      => InstanceOf[PlayerCommandDTO],
  required => 1,
);

has player => (
  is       => 'ro',
  isa      => InstanceOf[CommandExecutorPlayer],
  required => 1,
);

has player_logger => (
  is       => 'ro',
  isa      => InstanceOf[PlayerLogger],
  required => 1,
);

install_method execute => [], Any, sub ($self) {

  # コマンド実行失敗したとしても放置ターン数はリセットする
  # 備考: 旧版では自国でないことで失敗した場合は放置ターン数がリセットされなかった
  $self->player->idle_turns(0);

  my $failure_msg = $self->try_execute();
  if ( defined $failure_msg ) {
    $self->player_logger()->log_with_month($failure_msg);
    return;
  }
  $self->apply_effect();
  $self->after_apply_effect();
  $self->store() if $self->can('store');
};

install_method try_execute => [], Maybe[Str], sub ($self) {
  my ($command, $player) = ($self->command, $self->player);
  if ( $command->money_cost > 0 && $self->player->money < $command->money_cost ) {
    return "資金不足で実行できませんでした。";
  }
  if ( $command->rice_cost > 0 && $self->player->rice < $command->rice_cost ) {
    return "米不足で実行できませんでした。";
  }
  if ( $command->requires_own_town_to_execute && $self->player->town->country_id != $self->player->country_id ) {
    return "自国ではありません。";
  }
  return $self->can('on_try_execute') ? $self->on_try_execute() : undef;
};

install_method after_apply_effect => [], Any, sub ($self) {
  my ($command, $player) = ($self->command, $self->player);

  if ( $command->money_cost > 0 ) {
    $player->money( $player->money - $command->money_cost );
  }
  if ( $command->rice_cost > 0 ) {
    $player->rice( $player->rice - $command->rice_cost );
  }
};

1;
