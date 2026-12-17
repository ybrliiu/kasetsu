package Kasetsu::UseCase::Game::Command::AssembleUnit;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::SingleRowFile';
use constant UnitDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Unit';
use constant PlayerDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Player';

use aliased 'Kasetsu::UseCase::Game::PlayerLogger';

use List::Util qw( first );

has units => (
  is      => 'ro',
  isa     => ArrayRef[ InstanceOf[UnitDTO] ],
  lazy    => 1,
  builder => sub ($self) { TextDatabase->database->get_collection('units')->fetch_all_rows() },
);

has led_unit => (
  is      => 'ro',
  isa     => Maybe[ InstanceOf[UnitDTO] ],
  lazy    => 1,
  builder => '_build_led_unit',
);

install_method _build_led_unit => [], Maybe[ InstanceOf[UnitDTO] ], sub ($self) {
  first { $_->member_id eq $self->player->id && $_->id eq $self->player->id } $self->units->@*;
};

has unit_member_id_list => (
  is      => 'ro',
  isa     => ArrayRef[Str],
  lazy    => 1,
  builder => '_build_unit_member_id_list',
);

install_method _build_unit_member_id_list => [], ArrayRef[Str], sub ($self) {
  my $led_unit = $self->led_unit;
  return [] unless defined $led_unit;

  my @member_ids =
    map { $_->member_id }
    grep{ $_->member_id ne $led_unit->id && $_->id eq $led_unit->id } $self->units->@*;
  return \@member_ids;
};

has unit_member_file_of_id => (
  is      => 'ro',
  isa     => HashRef[ InstanceOf[SingleRowFile] ],
  lazy    => 1,
  builder => sub ($self) {
    my $players_dir = TextDatabase->database->get_collection('players');
    +{ map { $_ => $players_dir->file_of_id($_) } $self->unit_member_id_list->@* };
  },
);

has unit_member_of_id => (
  is      => 'ro',
  isa     => HashRef[ InstanceOf[PlayerDTO] ],
  lazy    => 1,
  builder => sub ($self) {
    my %map = map { $_->id => $_ }
      map { $_->is_exists() ? $_->fetch_row() : () }
      values $self->unit_member_file_of_id->%*;
    \%map;
  },
);

around try_execute => wrap_sub [ InstanceOf['Sub::WrapInType'], Invocant ], Maybe[Str], sub ($orig, $self) {
  my $failure_msg = $self->$orig();
  return $failure_msg if defined $failure_msg;

  if ( !defined $self->led_unit ) {
    return '隊長しか実行できません。';
  }
  return undef;
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my ($player, $unit, $town) = ($self->player, $self->led_unit, $self->player->town);

    for my $member (values $self->unit_member_of_id->%*) {
      $member->town_index($player->town_index);
      my $member_logger = PlayerLogger->new(
        player => $member,
        map { $_ => $self->player_logger->$_ } qw( game_date time ),
      );
      $member_logger->log_with_month("@{[ $unit->name ]}部隊は隊長の命令により@{[ $town->name ]}に集合させられました。");
    }

    $player->abilities->leadership->increment_exp();
    $player->contribution($player->contribution + 10);
    $self->player_logger->log_with_month("@{[ $unit->name ]}部隊を@{[ $town->name ]}に集合させました。");
  };
}

install_method store => [], Any, sub ($self) {
  for my $member_id (keys $self->unit_member_of_id->%*) {
    my $member_file = $self->unit_member_file_of_id->{$member_id};
    my $member      = $self->unit_member_of_id->{$member_id};
    $member_file->store_row($member);
  }
};

__PACKAGE__->meta->make_immutable;

1;
