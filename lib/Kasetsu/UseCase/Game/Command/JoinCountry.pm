package Kasetsu::UseCase::Game::Command::JoinCountry;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';
use aliased 'Kasetsu::UseCase::Game::CommandExecutor::PlayerWithCountry';

with 'Kasetsu::UseCase::Game::Command::Role';

use List::Util qw( first );
use Kasetsu::UseCase::Core::Logger qw( log_game );

sub target_country_id($self) { $self->player_command->extra_3 }

has countries => (
  is      => 'ro',
  isa     => ArrayRef[ InstanceOf[CountryDTO] ],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('countries')->fetch_all_rows() },
);

has target_country => (
  is      => 'ro',
  isa     => Maybe[ InstanceOf[CountryDTO] ],
  lazy    => 1,
  builder => sub ($self) { first { $_->id == $self->target_country_id } $self->countries->@* },
);

has is_blacklisted_player => (
  is      => 'ro',
  isa     => Bool,
  lazy    => 1,
  builder => '_build_is_blacklisted_player',
);

install_method _build_is_blacklisted_player => [], Bool, sub ($self) {
  my @blacklist = TextDatabase->database->get_collection('blacklist')->fetch_all_rows()->@*;
  # XXX: オリジナル実装のブラックリストの仕様はバグってる(memo.txt参照)
  # 一旦解雇された時点でどの国にも加入できないようにしている
  my $row = first { $_->player_id eq $self->player->id } @blacklist;
  defined $row;
};

install_method on_try_execute => [], Maybe[Str], sub ($self) {
  my $player_with_country = PlayerWithCountry->new(
    player    => $self->player,
    countries => $self->countries,
  );
  if ( $player_with_country->has_country ) {
    return '無所属国でなければ仕官できません。';
  }
  if ( !defined $self->target_country ) {
    return 'その国へは仕官できません。';
  }
  if ( $self->is_blacklisted_player ) {
    return $self->target_country->name . 'へ仕官は拒否されました';
  }
  return undef;
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;
    $player->country_id($self->target_country->id);
    $self->player_logger
      ->log_with_month($player->name . 'は' . $self->target_country->name . 'へ仕官しました。');

    my ($game_date, $time) = map { $self->player_logger->$_ } qw( game_date time );
    log_game($game_date->month . '月:' . $player->name . 'は' . $self->target_country->name . 'へ仕官しました。', $time);
  };
}

__PACKAGE__->meta->make_immutable;

1;
