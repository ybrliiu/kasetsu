package Kasetsu::UseCase::Game::Command::Role;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use Kasetsu::Infrastructure::TextDatabase;
use aliased 'Kasetsu::Infrastructure::TextDatabase::MultipleRowsFile';
use constant CommandDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Command';
use constant TownDTO    => 'Kasetsu::Infrastructure::TextDatabase::DTO::Town';

use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';
use constant PlayerLogger => 'Kasetsu::UseCase::Game::PlayerLogger';

use List::Util qw( first );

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

has towns_file => (
  is      => 'ro',
  isa     => InstanceOf[MultipleRowsFile],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('towns') },
);

has towns => (
  is      => 'ro',
  isa     => ArrayRef[InstanceOf[TownDTO]],
  lazy    => 1,
  builder => sub ($self) { $self->towns_file->fetch_all_rows() },
);

has player_town => (
  is      => 'ro',
  isa     => Maybe[InstanceOf[TownDTO]],
  lazy    => 1,
  builder => sub ($self) {
    first { $_->index == $self->player->town_index } $self->towns->@*;
  },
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
  my ($command, $player) = ($self->command_dto, $self->player);
  if ( $command->money_cost > 0 && $self->player->money < $command->money_cost ) {
    return "資金不足で実行できませんでした。";
  }
  if ( $command->rice_cost > 0 && $self->player->rice < $command->rice_cost ) {
    return "米不足で実行できませんでした。";
  }
  if ( $command->requires_own_town_to_execute && $self->player_town->country_id != $self->player->country_id ) {
    return "自国ではありません。";
  }
  return undef;
};

install_method after_apply_effect => [], Any, sub ($self) {
  my ($command, $player) = ($self->command_dto, $self->player);

  if ( $command->money_cost > 0 ) {
    $player->money( $player->money - $command->money_cost );
  }
  if ( $command->rice_cost > 0 ) {
    $player->rice( $player->rice - $command->rice_cost );
  }
};

1;
