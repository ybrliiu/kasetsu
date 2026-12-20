package Kasetsu::UseCase::Core::MaybeCountryFactory;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::UseCase::Core::MaybeCountry';
use constant CountryDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Country';

install_method create_none_country => [], InstanceOf[MaybeCountry], sub ($class) {
  my $dto = CountryDTO->new(
    id                    => 0,
    name                  => '無所属',
    color_id              => 0,
    months_since_founding => 0,
  );
  MaybeCountry->new(dto => $dto);
};

1;
