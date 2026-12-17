package Kasetsu::UseCase::Core::Player::WithRankRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use List::Util qw( min );

requires 'rank_points';

has ranks => (
  is => 'ro',
  isa => ArrayRef[Str],
  required => 1,
);

has points_to_next_rank => (
  is => 'ro',
  isa => Int,
  required => 1,
);

install_method rank_num => [], Int, sub ($self) {
  min( int $self->rank_points / $self->points_to_next_rank, $self->ranks->$#* );
};

install_method rank => [], Str, sub ($self) {
  $self->ranks->[ $self->rank_num ];
};

1;
