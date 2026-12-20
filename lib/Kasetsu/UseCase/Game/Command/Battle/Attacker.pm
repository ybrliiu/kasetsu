package Kasetsu::UseCase::Game::Command::Battle::Attacker;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with qw(
  Kasetsu::UseCase::Game::Command::Battle::PlayerRole
  Kasetsu::UseCase::Core::Player::WithCountryRole
);

use Kasetsu::Infrastructure::TextDatabase;
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::Player' => 'CommandExecutorPlayer';

BEGIN {
  has player => (
    is       => 'ro',
    isa      => InstanceOf[CommandExecutorPlayer],
    handles  => [ qw( dto abilities town weapon ), map { $_->name } PlayerDTO->meta->get_all_attributes ],
    required => 1,
  );
}

install_method country_position_attack_power_bonus => [], PositiveOrZeroInt, sub ($self) {
  my ($soldier, $player_id_of_position) = ($self->soldier, $self->country->player_id_of_position);

  if ( $self->id eq $player_id_of_position->great_general ) {
    return 10;
  }
  elsif ( $self->id eq $player_id_of_position->cavalry_general && $soldier->name_ja eq '騎馬兵' ) {
    return 10;
  }
  elsif ( $self->id eq $player_id_of_position->guard_general && $soldier->name_ja eq '護衛兵' ) {
    return 10;
  }
  elsif ( $self->id eq $player_id_of_position->archer_general && $soldier->name_ja eq '弓兵' ) {
    return 10;
  }
  elsif ( $self->id eq $player_id_of_position->infantry_general && $soldier->name_ja eq '雑兵' ) {
    return 10;
  }
  return 0;
};

BEGIN {
  install_method calc_attack_power => [], PositiveOrZeroInt, sub ($self) {
    $self->force
      + $self->weapon->power
      + $self->soldier_attack_power()
      + $self->country_position_attack_power_bonus();
  };
}

__PACKAGE__->meta->make_immutable;

1;
