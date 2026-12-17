package Kasetsu::UseCase::Game::Command::Conscript;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::PerlFileDatabase';
use constant SoldierDTO => 'Kasetsu::Infrastructure::PerlFileDatabase::DTO::Soldier';

use List::Util qw( first min max );

sub conscript_soldier_id($self) { $self->player_command->extra_2 }
sub conscript_soldier_count($self) { $self->player_command->extra_3 }

has soldier_to_conscript => (
  is      => 'ro',
  isa     => InstanceOf[SoldierDTO],
  lazy    => 1,
  builder => sub ($self) {
    my $conscript_soldier_id = $self->player_command->extra_2;
    my @soldiers = PerlFileDatabase->database->get_file('soldiers')->get_all_rows()->@*;
    first { $_->id == $self->conscript_soldier_id } @soldiers;
  },
);

around try_execute => wrap_sub [ InstanceOf['Sub::WrapInType'], Invocant ], Maybe[Str], sub ($orig, $self) {
  my $failure_msg = $self->$orig();
  return $failure_msg if defined $failure_msg;

  my ($player, $soldier) = ($self->player, $self->soldier_to_conscript);

  if ( $player->soldier_count == $player->leadership
      && $player->abilities_exp->soldier_id == $soldier->id ) {
    '【軍事】:兵士数が最大です。';
  }
  elsif ( $player->money < $soldier->price * $self->conscript_soldier_count ) {
    '【軍事】:所持金がたりません。';
  }
  # XXX: オリジナル実装では農民が足りるかどうかの判定を conscript_soldier_count * 10 でしていた
  # 移植版では実際に減少させる conscript_soldier_count * 5 と合わせている
  elsif ( $player->town->farmer < $self->conscript_soldier_count * 5 ) {
    '【軍事】:農民がたりません。';
  }
  elsif ( $player->town->loyalty < int $self->conscript_soldier_count / 10 ) {
    '【軍事】:農民が拒否しました。';
  }
  else {
    undef;
  }
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($player, $soldier, $town) =
      ($self->player, $self->soldier_to_conscript, $self->player->town);

    my $conscripted_soldier_count;
    if ( $player->abilities_exp->soldier_id + 0 == $soldier->id ) {
      my $increase_raw = $player->soldier_count + $self->conscript_soldier_count;
      $conscripted_soldier_count = min($increase_raw, $player->leadership) - $player->soldier_count;
      $player->soldier_count($player->soldier_count + $conscripted_soldier_count);
    }
    else {
      $conscripted_soldier_count = min($self->conscript_soldier_count, $player->leadership);
      $player->soldier_count($conscripted_soldier_count);
    }

    {
      my $soldier_training = max($player->soldier_training - $conscripted_soldier_count, 0);
      $player->soldier_training($soldier_training);
    }

    $player->abilities_exp->soldier_id($self->conscript_soldier_id);
    $player->contribution($player->contribution + 10);
    $player->money($player->money - $soldier->price * $conscripted_soldier_count);
    $town->farmer($town->farmer - $conscripted_soldier_count * 5);
    $town->loyalty($town->loyalty - int $conscripted_soldier_count / 10);
    $player->abilities->force->increment_exp();
    $self->player_logger
      ->log_with_month("@{[ $soldier->name_ja ]}を<font color=red>+${conscripted_soldier_count}</font>徴兵しました。");
  };
}

install_method store => [], Any, sub ($self) {
  TextDatabase->database->get_collection('towns')->store_row($self->player->town);
};

__PACKAGE__->meta->make_immutable;

1;
