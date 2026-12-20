package Kasetsu::UseCase::Game::Command::RecruitPlayer;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant OfferLetterDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::OfferLetter';

sub recruit_player_name($self) { $self->player_command->extra_1 }
sub offer_letter_message($self) { $self->player_command->extra_2 }
sub recruit_player_id($self) { $self->player_command->extra_3 }
sub sender_country_id($self) { $self->player_command->extra_4 }

has offer_letter => (
  is      => 'ro',
  isa     => InstanceOf[OfferLetterDTO],
  lazy    => 1,
  builder => sub ($self) {
    OfferLetterDTO->new(
      receiver_id       => $self->recruit_player_id,
      sender_id         => $self->player->id,
      sender_town_index => $self->player->town_index,
      sender_name       => $self->player->name,
      message           => $self->offer_letter_message,
      receiver_name     => $self->recruit_player_name,
      send_at_formatted => $self->player_command->entered_at,
      sender_icon       => $self->player->icon,
      sender_country_id => $self->sender_country_id,
    );
  },
);

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;
    
    $player->contribution( $player->contribution + 30 );
    $player->abilities->popular->increment_exp();
    $self->player_logger->log_with_month($self->recruit_player_name . 'に密書を送りました。');
  };
}

install_method store => [], Any, sub ($self) {
  my $offer_letters_file = TextDatabase->database->get_collection('offer_letters');
  $offer_letters_file->append_row($self->offer_letter);
};

__PACKAGE__->meta->make_immutable;

1;
