package Kasetsu::UseCase::Game::Command::TradeRice;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use List::Util qw( min );
use Types::Common::Numeric qw( PositiveInt );

use constant TRADE_MAX => 3000;

sub trade_rice_price ($self) { $self->player_command->extra_2 }

has sell_amount => (
  is      => 'ro',
  isa     => PositiveInt,
  lazy    => 1,
  builder => sub ($self) { min($self->player_command->extra_3, TRADE_MAX) },
);

has resource_to_sell => (
  is      => 'ro',
  isa     => Enum[qw( money rice )],
  lazy    => 1,
  builder => sub ($self) { !!$self->player_command->extra_1 ? 'rice' : 'money' },
);

around try_execute => wrap_sub [ InstanceOf['Sub::WrapInType'], Invocant ], Maybe[Str], sub ($orig, $self) {
  my $failure_msg = $self->$orig();
  return $failure_msg if defined $failure_msg;

  if ( $self->resource_to_sell eq 'money' ) {
    if ( $self->sell_amount > $self->player->money ) {
      return '【商人】：所持金がたりません。';
    }
  }
  else {
    if ( $self->sell_amount > $self->player->rice ) {
      return '【商人】：米がたりません。';
    }
  }
  return undef;
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    $self->resource_to_sell eq 'money' ? $self->_sell_money() : $self->_sell_rice();
    $self->player->abilities->intellect->increment_exp();
  };
}

install_method _sell_money => [], Any, sub ($self) {
  my $player = $self->player;

  my $buy_amount = int( ( 2 - $self->trade_rice_price ) * $self->sell_amount );
  $player->money( $player->money - $self->sell_amount );
  $player->rice( $player->rice + $buy_amount );
  $self->player_logger
    ->log_with_month("【商人】:金@{[ $self->sell_amount ]}を支払って${buy_amount}の米を買いました。");
};

install_method _sell_rice => [], Any, sub ($self) {
  my $player = $self->player;

  my $buy_amount = int( $self->trade_rice_price * $self->sell_amount );
  $player->rice( $player->rice - $self->sell_amount );
  $player->money( $player->money + $buy_amount );
  $self->player_logger
    ->log_with_month("【商人】:@{[ $self->sell_amount ]}の米を売って${buy_amount}の金を買いました。");
};

__PACKAGE__->meta->make_immutable;

1;
