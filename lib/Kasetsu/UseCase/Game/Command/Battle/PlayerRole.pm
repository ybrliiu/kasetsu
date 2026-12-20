package Kasetsu::UseCase::Game::Command::Battle::PlayerRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

with qw(
  Kasetsu::UseCase::Core::Player::WithWeaponRole
  Kasetsu::UseCase::Core::Player::WithSoldierRole
);

requires qw( dto calc_attack_power );

has earned_contribution => (
  is      => 'rw',
  isa     => PositiveOrZeroInt,
  default => 0,
);

install_method soldier_attack_power => [], PositiveOrZeroInt, sub ($self) {
  my $soldier = $self->soldier;
  if ( $soldier->name_ja eq '神鬼兵' ) {
    return $self->intellect;
  }
  return $soldier->attack_power;
};

install_method calc_defense_power => [], PositiveOrZeroInt, sub ($self) {
  $self->soldier->defense_power + int( $self->soldier_training / 2.5 );
};

1;

__END__

=encoding utf8

=head1 NAME

    Kasetsu::UseCase::Game::Command::Battle::PlayerRole

=head1 DESCRIPTION

    戦闘コマンドにおけるプレイヤーの振る舞いを定義するロール

=cut

