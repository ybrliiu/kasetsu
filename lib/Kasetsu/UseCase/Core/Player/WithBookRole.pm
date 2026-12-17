package Kasetsu::UseCase::Core::Player::WithBookRole;
use Kasetsu::Base;
use Mouse::Role;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use constant BookDTO => 'Kasetsu::Infrastructure::TextDatabase::DTO::Book';

requires 'book_index';

has book => (
  is      => 'ro',
  isa     => InstanceOf[BookDTO],
  lazy    => 1,
  builder => sub ($self) {
    TextDatabase->database
      ->get_collection('books')
      ->fetch_row_by_index($self->book_index);
  },
);

1;
