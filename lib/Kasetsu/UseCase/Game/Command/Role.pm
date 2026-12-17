package Kasetsu::UseCase::Game::Command::Role;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use Kasetsu::Infrastructure::TextDatabase;
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use constant CommandDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Command';
use constant PlayerLogger => 'Kasetsu::UseCase::Game::PlayerLogger';

requires qw( apply_effect ); # store も定義されているなら呼び出される

has command_dto => (
  is       => 'ro',
  isa      => InstanceOf[CommandDTO],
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
  my $error_msg = $self->try_execute();
  if ( defined $error_msg ) {
    $self->player_logger()->log_with_month($error_msg);
    return;
  }
  $self->apply_effect();
  $self->store() if $self->can('store');
};

install_method try_execute => [], Maybe[Str], sub ($self) {
  my ($command, $player) = ($self->command_dto, $self->player);
  if ( $command->money_cost > 0 && $self->player->money < $command->money_cost ) {
    return "資金不足で実行できませんでした。";
  }
  if ( $command->rice_cost > 0 && $self->player->rice < $command->rice_cost ) {
    return "米不足で実行できませんでした。";
  }
  return undef;
};

after apply_effect => wrap_method [], Any, sub ($self) {
  my ($command, $player) = ($self->command_dto, $self->player);
  if ( $command->money_cost > 0 ) {
    $player->money( $player->money - $command->money_cost );
  }
  if ( $command->rice_cost > 0 ) {
    $player->rice( $player->rice - $command->rice_cost );
  }
};

1;
