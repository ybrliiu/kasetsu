package Kasetsu::UseCase::Game::Command::BuyBook;
use Kasetsu::Base;
use Mouse;
use namespace::autoclean;

with 'Kasetsu::UseCase::Game::Command::Role';

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant BookDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Book';

has target_book => (
  is      => 'ro',
  isa     => InstanceOf[BookDTO],
  lazy    => 1,
  builder => sub ($self) {
    TextDatabase->database->get_collection('books')->fetch_row_by_index($self->player_command->extra_3);
  },
);

has book_sell_price => (
  is      => 'ro',
  isa     => PositiveOrZeroInt,
  lazy    => 1,
  builder => sub ($self) { int $self->player->book->price * 0.6 },
);

around try_execute => wrap_sub [ InstanceOf['Sub::WrapInType'], Invocant ], Maybe[Str], sub ($orig, $self) {
  my $failure_msg = $self->$orig();
  return $failure_msg if defined $failure_msg;

  my $target_book = $self->target_book;
  if ( $target_book->price > $self->player->money + $self->book_sell_price ) {
    return "所持金がたりません。@{[ $target_book->name ]} 金:@{[ $target_book->price ]}";
  }
  return undef;
};

BEGIN {
  install_method apply_effect => [], Any, sub ($self) {
    my $player = $self->player;
    my $sold_book = $player->book;
    $player->book_index( $self->target_book->index );
    $player->money( $player->money - $self->target_book->price + $self->book_sell_price );
    $self->player_logger->log_with_month("書籍:@{[ $self->target_book->name ]}を購入しました。");
  };
}

__PACKAGE__->meta->make_immutable;

1;
