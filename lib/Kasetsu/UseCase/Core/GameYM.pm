package Kasetsu::UseCase::Core::GameYM;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

has year_of_game_start => (
  is => 'ro',
  isa => Int,
  required => 1,
);

has game_date_dto => (
  is => 'ro',
  isa => InstanceOf['Kasetsu::Infrastructure::TextDatabase::DTO::GameDate'],
  handles => [qw( elapsed_year month )],
  required => 1,
);

install_method format => [], Str, sub ($self) {
  sprintf('%02d年%02d月', $self->year_of_game_start + $self->elapsed_year, $self->month);
};

__PACKAGE__->meta->make_immutable();

1;
