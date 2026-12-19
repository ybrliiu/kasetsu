package Kasetsu::UseCase::Core::Player::WithCountryRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';
use aliased 'Kasetsu::UseCase::Core::Player::WithCountryRole::Country';

use List::Util qw( first );

requires 'country_id';

has countries => (
  is       => 'ro',
  isa      => ArrayRef[ InstanceOf[CountryDTO] ],
  required => 1,
);

has country => (
  is      => 'ro',
  isa     => InstanceOf[Country],
  lazy    => 1,
  builder => '_build_country',
);

install_method _build_country => [], InstanceOf[Country], sub ($self) {
  my $dto = do {
    if ( $self->country_id == 0 ) {
      $self->_create_null_country_dto();
    }
    else {
      ( first { $_->id == $self->country_id } $self->countries->@* ) // $self->_create_null_country_dto();
    }
  };
  Country->new(dto => $dto);
};

install_method _create_null_country_dto => [], InstanceOf[CountryDTO], sub ($self) {
  CountryDTO->new(
    id                     => 0,
    name                   => '無所属',
    color_id               => 0,
    months_after_establish => 0,
  );
};

install_method has_country => [], Bool, sub ($self) {
  !$self->country->is_null();
};

1;
