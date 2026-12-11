package Test::Kasetsu::TextDatabase::DTOFactory;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::Database';
use Kasetsu::Infrastructure::TextDatabase::Record qw( RecordType );

install_method create => [ Str, HashRef ], Object, sub ($class, $collection_name, $override_params) {
  my $db = TextDatabase->database;
  my $collection = $db->get_collection($collection_name);
  my $default_params = _default_params($collection->record);
  $collection->record->dto_class->new(
    %$default_params,
    %$override_params,
  );
};

install_sub _default_params => RecordType, HashRef, sub ($record) {
  my %default_params = map {
    if ( $_->does('Kasetsu::Infrastructure::TextDatabase::NestedColumnRole') ) {
      $_->name => $_->record->dto_class->new( _default_params($_->record)->%* );
    }
    else {
      my $default_value = +{
        Str => '-',
        Num => 0,
        Int => 0,
        Bool => !!0,
      }->{$_->type_constraint->name} // 0;
      $_->name => $default_value;
    }
  } $record->columns->@*;
  \%default_params;
};

1;
