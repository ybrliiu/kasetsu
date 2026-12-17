package Kasetsu::UseCase::Game::Command::BuyWeapon;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant WeaponDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Weapon';

has target_weapon => (
  is      => 'ro',
  isa     => InstanceOf[WeaponDTO],
  lazy    => 1,
  builder => sub ($self) {
    TextDatabase->database->get_collection('weapons')->fetch_row_by_index($self->player_command->extra_3);
  },
);

has weapon_sell_price => (
  is      => 'ro',
  isa     => PositiveOrZeroInt,
  lazy    => 1,
  builder => sub ($self) { int $self->player->weapon->price * 0.6 },
);

around try_execute => wrap_sub [ InstanceOf['Sub::WrapInType'], Invocant ], Maybe[Str], sub ($orig, $self) {
  my $failure_msg = $self->$orig();
  return $failure_msg if defined $failure_msg;

  my $target_weapon = $self->target_weapon;
  if ( $target_weapon->price > $self->player->money + $self->weapon_sell_price ) {
    return "所持金がたりません。@{[ $target_weapon->name ]} 金:@{[ $target_weapon->price ]}";
  }
  return undef;
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;
    my $sold_weapon = $player->weapon;
    $player->weapon_index( $self->target_weapon->index );
    $player->money( $player->money - $self->target_weapon->price + $self->weapon_sell_price );
    $self->player_logger
      ->log_with_month("武器:@{[ $sold_weapon->name ]}を金<font color=red>@{[ $self->weapon_sell_price ]}</font>で売り@{[ $self->target_weapon->name ]}を購入しました。");
  };
}

__PACKAGE__->meta->make_immutable;

1;
