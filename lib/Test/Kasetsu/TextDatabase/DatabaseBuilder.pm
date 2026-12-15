package Test::Kasetsu::TextDatabase::DatabaseBuilder;
use Kasetsu::Base;
use namespace::autoclean;

use aliased 'Kasetsu::Infrastructure::TextDatabase';
use aliased 'Kasetsu::Infrastructure::TextDatabase::Database';
use aliased 'Kasetsu::Infrastructure::TextDatabase::Directory';

use File::Temp;
use builtin qw( indexed );

install_method build => ArrayRef[Str], [
  InstanceOf[Database], ArrayRef[ InstanceOf[qw( File::Temp File::Temp::Dir )] ]
], sub ($class, $collection_names) {
  my @origin_collections = map { TextDatabase->database->get_collection($_) } @$collection_names;
  my @temp_files = map { $_ isa Directory ? File::Temp->newdir() : File::Temp->new() } @origin_collections;
  my $db = Database->new();
  for my ($i, $origin_collection) (indexed @origin_collections) {
    my %origin_params =
      map { $_ => $origin_collection->$_ }
      map { $_->name }
      grep { !$_->is_lazy }
      $origin_collection->meta->get_all_attributes;
    my $collection = (ref $origin_collection)->new(
      %origin_params,
      path => "$temp_files[$i]", # stringify で ファイル名/ディレクトリ名 になる
    );
    $db->add_collection($collection_names->[$i], $collection);
  }
  ($db, \@temp_files);
};

1;
